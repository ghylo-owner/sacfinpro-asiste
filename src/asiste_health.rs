//! SacfinPro Asiste: device health for support monitoring, read with Windows functions (no programs launched).

use serde_json::{json, Value};
use windows::{
    core::HSTRING,
    Win32::{Storage::FileSystem::GetDiskFreeSpaceExW, System::SystemInformation::GetTickCount64},
};
use windows_service::{
    service::{ServiceAccess, ServiceState},
    service_manager::{ServiceManager, ServiceManagerAccess},
};
use winreg::{enums::HKEY_LOCAL_MACHINE, RegKey};

pub fn measure() -> Value {
    let mut v = json!({ "origen": "servicio", "sql_estado": sql_state() });
    if let Some((free, total)) = disk() {
        v["disco_libre_gb"] = json!(gb(free));
        v["disco_total_gb"] = json!(gb(total));
    }
    if let Ok(key) = RegKey::predef(HKEY_LOCAL_MACHINE)
        .open_subkey("SYSTEM\\CurrentControlSet\\Control\\Print\\Printers")
    {
        v["impresoras"] = json!(key.enum_keys().flatten().count());
    }
    let up = unsafe { GetTickCount64() };
    let boot = hbb_common::chrono::Utc::now()
        - hbb_common::chrono::Duration::milliseconds(i64::try_from(up).unwrap_or_default());
    v["arranque"] = json!(boot.format("%Y-%m-%dT%H:%M:%SZ").to_string());
    v
}

fn gb(bytes: u64) -> f64 {
    (bytes as f64 / 1_073_741_824.0 * 100.0).round() / 100.0
}

fn disk() -> Option<(u64, u64)> {
    let drive = std::env::var("SystemDrive").unwrap_or_else(|_| "C:".to_owned());
    let (mut free, mut total) = (0u64, 0u64);
    unsafe {
        GetDiskFreeSpaceExW(
            &HSTRING::from(format!("{drive}\\")),
            Some(&mut free),
            Some(&mut total),
            None,
        )
    }
    .ok()?;
    Some((free, total))
}

/// SQL Server instances that start with Windows or are running: "MSSQL$NAME: Running; ...".
fn sql_state() -> String {
    let Ok(services) =
        RegKey::predef(HKEY_LOCAL_MACHINE).open_subkey("SYSTEM\\CurrentControlSet\\Services")
    else {
        return String::new();
    };
    let Ok(manager) = ServiceManager::local_computer(None::<&str>, ServiceManagerAccess::CONNECT)
    else {
        return String::new();
    };
    let mut found = Vec::new();
    for name in services.enum_keys().flatten() {
        let upper = name.to_uppercase();
        if upper != "MSSQLSERVER" && !upper.starts_with("MSSQL$") {
            continue;
        }
        let automatic = services
            .open_subkey(&name)
            .and_then(|k| k.get_value::<u32, _>("Start"))
            .map_or(false, |start| start == 2);
        let Ok(state) = manager
            .open_service(&name, ServiceAccess::QUERY_STATUS)
            .and_then(|s| s.query_status())
            .map(|s| s.current_state)
        else {
            continue;
        };
        if automatic || state == ServiceState::Running {
            found.push(format!("{name}: {state:?}"));
        }
    }
    found.join("; ")
}
