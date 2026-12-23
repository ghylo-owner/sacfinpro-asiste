//! SacfinPro Asiste: automatic update of the installed program (Windows).
//!
//! Runs in the server process of the installed service, which already has the permission to replace the program.
//! Once a day it asks our own API whether support released a version for this device. The answer is signed with a
//! key kept outside the server, so neither the API nor the network can make a device install something else, and
//! only newer versions are accepted. Nothing is installed while a remote session is open.

use hbb_common::{
    anyhow::anyhow,
    bail,
    config::{self, Config},
    log,
    rand::{self, Rng},
    sodiumoxide::crypto::sign,
    tokio, ResultType,
};
use serde_json::{json, Value};
use std::{path::PathBuf, sync::Once, time::Duration};

/// Setting "Auto update": on unless the customer turns it off ("enable-" options default to yes).
pub const OPTION_ENABLED: &str = "enable-asiste-auto-update";
/// "<version>|<launched installs>": a version that does not get installed is not retried forever.
const OPTION_ATTEMPTS: &str = "asiste-actualiza-intentos";
const PUBLIC_KEY: &str = "I9tsLNVIue4/F64Wkac5AbdicX06ZYHI100gTU8zqQU=";
const PRODUCT: &str = "SacfinProAsiste";
const DOWNLOAD_PREFIX: &str = "https://ia.ghylo.net/asiste/api/asiste/paquete/";
const MAX_ATTEMPTS: u32 = 3;
const MAX_SIZE: u64 = 150 * 1024 * 1024;

const FIRST_CHECK: Duration = Duration::from_secs(3 * 60);
const EVERY: Duration = Duration::from_secs(24 * 60 * 60);
const RETRY: Duration = Duration::from_secs(30 * 60);

static START: Once = Once::new();

#[derive(Debug, PartialEq)]
struct Release {
    version: String,
    url: String,
    sha256: String,
    size: u64,
}

pub fn start() {
    START.call_once(|| {
        std::thread::spawn(|| {
            // The devices of a customer are turned on at the same time: spread them over two minutes.
            std::thread::sleep(
                FIRST_CHECK + Duration::from_secs(rand::thread_rng().gen_range(0..120)),
            );
            loop {
                let wait = match check() {
                    Ok(wait) => wait,
                    Err(err) => {
                        log::warn!("Asiste update: {err}");
                        RETRY
                    }
                };
                std::thread::sleep(wait);
            }
        });
    });
}

fn check() -> ResultType<Duration> {
    if !config::option2bool(OPTION_ENABLED, &Config::get_option(OPTION_ENABLED)) {
        return Ok(EVERY);
    }
    if !crate::updater::has_no_active_conns() {
        return Ok(RETRY);
    }
    let saved = Config::get_option(OPTION_ATTEMPTS);
    let Some(answer) = ask(&saved) else {
        return Ok(RETRY);
    };
    let Some(release) = offered(&answer, crate::VERSION, PUBLIC_KEY)? else {
        return Ok(EVERY);
    };
    let attempts = attempts_of(&saved, &release.version);
    if attempts >= MAX_ATTEMPTS {
        log::warn!(
            "Asiste update: {} was not installed after {attempts} attempts",
            release.version
        );
        return Ok(EVERY);
    }
    let file: PathBuf =
        std::env::temp_dir().join(format!("SacfinProAsiste-actualiza-{}.exe", release.version));
    log::info!("Asiste update: downloading {}", release.version);
    crate::updater::ensure_verified_update_artifact(
        &release.url,
        &file,
        release.size,
        &release.sha256,
    )?;
    // The download takes a while: somebody may have connected meanwhile.
    if !crate::updater::has_no_active_conns() {
        return Ok(RETRY);
    }
    Config::set_option(
        OPTION_ATTEMPTS.to_owned(),
        format!("{}|{}", release.version, attempts + 1),
    );
    log::info!("Asiste update: installing {}", release.version);
    crate::updater::update_new_version(false, &release.version, &file, &release.sha256);
    // If it works this process is replaced; otherwise it is tried again tomorrow.
    Ok(EVERY)
}

#[tokio::main(flavor = "current_thread")]
async fn ask(attempts: &str) -> Option<Value> {
    let base = crate::asiste_monitor::api_base()?;
    let body = json!({ "version": crate::VERSION, "intentos": attempts });
    crate::asiste_monitor::post(&base, "actualizacion", body).await
}

fn attempts_of(saved: &str, version: &str) -> u32 {
    match saved.split_once('|') {
        Some((v, n)) if v == version => n.parse().unwrap_or(MAX_ATTEMPTS),
        _ => 0,
    }
}

/// `None`: nothing for this device. An answer that is not exactly what support signed is an error.
fn offered(answer: &Value, current: &str, public_key: &str) -> ResultType<Option<Release>> {
    let (Some(content), Some(signature)) = (
        answer["contenido_b64"].as_str(),
        answer["firma_b64"].as_str(),
    ) else {
        return Ok(None);
    };
    let content = crate::decode64(content)?;
    let signature = sign::Signature::from_bytes(&crate::decode64(signature)?)
        .map_err(|_| anyhow!("malformed signature"))?;
    let key = sign::PublicKey::from_slice(&crate::decode64(public_key)?)
        .ok_or_else(|| anyhow!("malformed public key"))?;
    if !sign::verify_detached(&signature, &content, &key) {
        bail!("the signature is not from SacfinPro");
    }
    let v: Value = serde_json::from_slice(&content)?;
    let text = |k: &str| v[k].as_str().unwrap_or_default().to_owned();
    let release = Release {
        version: text("version"),
        url: text("url"),
        sha256: text("sha256").to_ascii_lowercase(),
        size: v["tamano"].as_u64().unwrap_or_default(),
    };
    let Some(new) = version_parts(&release.version) else {
        bail!("invalid version '{}'", release.version);
    };
    if text("producto") != PRODUCT
        || !release.url.starts_with(DOWNLOAD_PREFIX)
        || release.sha256.len() != 64
        || !release.sha256.chars().all(|c| c.is_ascii_hexdigit())
        || release.size == 0
        || release.size > MAX_SIZE
    {
        bail!("invalid release data for {}", release.version);
    }
    let Some(current) = version_parts(current) else {
        bail!("invalid current version '{current}'");
    };
    Ok((new > current).then_some(release))
}

/// Exactly three numbers: the version is also part of a file name.
fn version_parts(v: &str) -> Option<[u32; 3]> {
    let mut parts = v.split('.');
    let mut out = [0; 3];
    for n in out.iter_mut() {
        let p = parts.next()?;
        if p.is_empty() || p.len() > 5 || !p.bytes().all(|b| b.is_ascii_digit()) {
            return None;
        }
        *n = p.parse().ok()?;
    }
    parts.next().is_none().then_some(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn signed(data: Value, secret: &sign::SecretKey) -> Value {
        let content = data.to_string();
        json!({
            "contenido_b64": crate::encode64(&content),
            "firma_b64": crate::encode64(sign::sign_detached(content.as_bytes(), secret).to_bytes()),
        })
    }

    fn data(version: &str) -> Value {
        json!({ "producto": PRODUCT, "version": version, "url": format!("{DOWNLOAD_PREFIX}a.exe"),
                "sha256": "AB".repeat(32), "tamano": 1000 })
    }

    #[test]
    fn only_signed_newer_versions() {
        hbb_common::sodiumoxide::init().ok();
        let (public, secret) = sign::gen_keypair();
        let key = crate::encode64(public.as_ref());
        let get = |v: Value| offered(&signed(v, &secret), "1.7.2", &key);
        assert_eq!(get(data("1.7.3")).unwrap().unwrap().version, "1.7.3");
        assert_eq!(
            get(data("1.10.0")).unwrap().unwrap().sha256,
            "ab".repeat(32)
        );
        assert!(get(data("1.7.2")).unwrap().is_none());
        assert!(get(data("1.6.9")).unwrap().is_none());
        assert!(offered(&json!({ "ok": true }), "1.7.2", &key)
            .unwrap()
            .is_none());

        let other = sign::gen_keypair().1;
        assert!(offered(&signed(data("1.7.3"), &other), "1.7.2", &key).is_err());
        let mut changed = signed(data("1.7.3"), &secret);
        changed["contenido_b64"] = json!(crate::encode64(data("1.7.4").to_string()));
        assert!(offered(&changed, "1.7.2", &key).is_err());
        assert!(offered(&signed(data("1.7.3"), &secret), "1.7.2", PUBLIC_KEY).is_err());
    }

    #[test]
    fn rejects_invalid_data_even_if_signed() {
        hbb_common::sodiumoxide::init().ok();
        let (public, secret) = sign::gen_keypair();
        let key = crate::encode64(public.as_ref());
        for (field, value) in [
            ("producto", json!("RustDesk")),
            ("url", json!("https://example.com/a.exe")),
            (
                "url",
                json!("http://ia.ghylo.net/asiste/api/asiste/paquete/a.exe"),
            ),
            ("sha256", json!("12")),
            ("tamano", json!(0)),
            ("tamano", json!(MAX_SIZE + 1)),
            ("version", json!("1.7.3/../x")),
            ("version", json!("1.7")),
        ] {
            let mut v = data("1.7.3");
            v[field] = value;
            assert!(
                offered(&signed(v, &secret), "1.7.2", &key).is_err(),
                "{field}"
            );
        }
    }

    #[test]
    fn attempts_are_per_version() {
        assert_eq!(attempts_of("", "1.7.3"), 0);
        assert_eq!(attempts_of("1.7.3|2", "1.7.3"), 2);
        assert_eq!(attempts_of("1.7.3|3", "1.7.4"), 0);
        assert_eq!(attempts_of("1.7.3|x", "1.7.3"), MAX_ATTEMPTS);
    }
}
