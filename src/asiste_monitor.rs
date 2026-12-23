//! SacfinPro Asiste: own module on top of RustDesk 1.5.4 (AGPL-3.0).
//!
//! Runs inside the server process, so it works with the window closed:
//! - every hour it reports disk, SQL Server, printers and boot time to the Asiste API;
//! - if (and only if) the customer turned on "Dar la clave a soporte SacfinPro", this device creates a
//!   random permanent password and hands it to support over HTTPS. Support can ask the device to create
//!   a new one or to remove it, but never chooses the password nor turns the option on.

use hbb_common::{
    chrono,
    config::Config,
    log,
    tokio::{self, time::sleep},
};
use serde_json::{json, Value};
use std::{path::PathBuf, sync::Once, time::Duration};

/// Set to "Y" only by the customer, in this device's settings.
pub const OPTION_ACCESS: &str = "asiste-acceso-soporte";
/// "": nothing delivered; "P": delivery not confirmed; "Y": support has the current password;
/// "R": removed here, support not told yet.
pub const OPTION_ACCESS_STATE: &str = "asiste-acceso-estado";
/// Last device name support assigned from the panel: only that name is removed when support clears it.
const OPTION_NAME_FROM_SUPPORT: &str = "asiste-nombre-soporte";

const STEP_SECS: u64 = 15;
const POLL_STEPS: u64 = 5 * 60 / STEP_SECS;
const HEALTH_STEPS: u64 = 60 * 60 / STEP_SECS;
const PASSWORD_LEN: usize = 20;

static START: Once = Once::new();

pub fn start() {
    START.call_once(|| {
        std::thread::spawn(run);
    });
}

#[tokio::main(flavor = "current_thread")]
async fn run() {
    sleep(Duration::from_secs(45)).await;
    let mut step: u64 = 0;
    loop {
        if let Some(base) = api_base() {
            #[cfg(windows)]
            if step % HEALTH_STEPS == 0 {
                post(&base, "salud", health::measure()).await;
            }
            access(&base, step % POLL_STEPS == 0).await;
            if step % POLL_STEPS == 0 {
                support_name(&base).await;
            }
        }
        step = step.wrapping_add(1);
        sleep(Duration::from_secs(STEP_SECS)).await;
    }
}

/// Only HTTPS: the access password travels through it.
pub(crate) fn api_base() -> Option<String> {
    let url = crate::common::get_api_server(
        Config::get_option("api-server"),
        Config::get_option("custom-rendezvous-server"),
    );
    (url.starts_with("https://") && !crate::is_public(&url))
        .then(|| url.trim_end_matches('/').to_owned())
}

pub(crate) async fn post(base: &str, route: &str, mut body: Value) -> Option<Value> {
    body["id"] = json!(Config::get_id());
    body["uuid"] = json!(crate::encode64(hbb_common::get_uuid()));
    let url = format!("{base}/api/asiste/{route}");
    match crate::post_request(url, body.to_string(), "").await {
        Ok(text) => serde_json::from_str(&text).ok(),
        Err(err) => {
            hbb_common::throttled_log!(
                crate::common::API_LOG_INTERVAL,
                warn,
                "Asiste {route} failed: {err:?}"
            );
            None
        }
    }
}

fn accepted(answer: &Option<Value>) -> bool {
    answer.as_ref().map_or(false, |v| v["ok"] == json!(true))
}

fn set_state(value: &str) {
    Config::set_option(OPTION_ACCESS_STATE.to_owned(), value.to_owned());
}

async fn access(base: &str, poll: bool) {
    let wanted = Config::get_option(OPTION_ACCESS) == "Y";
    let state = Config::get_option(OPTION_ACCESS_STATE);
    if !wanted {
        let shared = state == "Y" || state == "P";
        if shared {
            revoke();
        }
        // Retried on every poll until support confirms it forgot the password.
        if shared || (state == "R" && poll) {
            notify_revoked(base).await;
        }
        return;
    }
    if state != "Y" {
        if poll || state.is_empty() {
            deliver(base).await;
        }
        return;
    }
    if !poll {
        return;
    }
    let Some(answer) = post(base, "acceso", json!({})).await else {
        return;
    };
    match answer["pedido"].as_str() {
        Some("rotar") => deliver(base).await,
        Some("quitar") => {
            Config::set_option(OPTION_ACCESS.to_owned(), "".to_owned());
            revoke();
            notify_revoked(base).await;
        }
        _ => {}
    }
}

async fn deliver(base: &str) {
    // A lost answer is retried on the next poll with another password.
    set_state("P");
    let password = Config::get_auto_password(PASSWORD_LEN);
    if accepted(&post(base, "acceso", json!({ "clave": password })).await) {
        // The customer may have turned it off while waiting for the answer.
        if Config::get_option(OPTION_ACCESS) != "Y" {
            set_state("R");
        } else if Config::set_permanent_password(&password) {
            set_state("Y");
            log::info!("Asiste: support access password renewed");
        }
    }
}

/// The local password goes first: removing the access does not depend on the network.
fn revoke() {
    Config::set_permanent_password("");
    set_state("R");
    log::info!("Asiste: support access removed");
}

async fn notify_revoked(base: &str) {
    if accepted(&post(base, "acceso", json!({ "activo": false })).await) {
        set_state("");
    }
}

/// Chat line shown to the customer when the technician starts or stops recording.
pub fn recording_notice(recording: bool) -> String {
    if recording {
        "AVISO: el técnico empezó a GRABAR la pantalla de esta sesión. Si no está de acuerdo, pídale que la detenga o pulse Desconectar."
    } else {
        "AVISO: el técnico detuvo la grabación de esta sesión."
    }
    .to_owned()
}

/// Recordings made by the technician, sorted by month and by device: <dir>\2026-12\<id>.
pub fn recording_dir(dir: String, id: &str) -> String {
    if dir.is_empty() {
        return dir;
    }
    let device: String = id
        .chars()
        .map(|c| if c.is_ascii_alphanumeric() { c } else { '_' })
        .collect();
    PathBuf::from(dir)
        .join(chrono::Local::now().format("%Y-%m").to_string())
        .join(device)
        .to_string_lossy()
        .to_string()
}

#[cfg(windows)]
#[path = "asiste_health.rs"]
mod health;

/// Name the customer gave this device in Asiste settings ("preset-device-name"), shown to the technician
/// instead of the Windows computer name.
pub fn device_name() -> Option<String> {
    let name = Config::get_option(base::config::keys::OPTION_PRESET_DEVICE_NAME);
    let name = name.trim();
    (!name.is_empty()).then(|| name.chars().take(60).collect())
}

/// Applies the name support gave this device in the panel. A name the customer typed is replaced only
/// when support sets a new one, and support clearing its name leaves the customer's own name alone.
async fn support_name(base: &str) {
    let Some(answer) = post(base, "nombre", json!({})).await else {
        return;
    };
    let Some(name) = answer["nombre"].as_str() else {
        return;
    };
    let name: String = name.trim().chars().take(60).collect();
    let given = Config::get_option(OPTION_NAME_FROM_SUPPORT);
    if name == given {
        return;
    }
    let key = ::base::config::keys::OPTION_PRESET_DEVICE_NAME;
    if !name.is_empty() {
        Config::set_option(key.to_owned(), name.clone());
        log::info!("Asiste: device name set by support");
    } else if Config::get_option(key) == given {
        Config::set_option(key.to_owned(), "".to_owned());
    }
    Config::set_option(OPTION_NAME_FROM_SUPPORT.to_owned(), name);
}
