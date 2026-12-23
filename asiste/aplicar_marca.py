#!/usr/bin/env python3
"""SacfinPro Asiste: aplica la marca y el servidor propio sobre el código de RustDesk.

Idempotente: cada cambio se reconoce como «pendiente», «ya aplicado» o «drift»
(el texto original ya no existe y el nuevo tampoco: el código de RustDesk cambió
y hay que revisar este script). En drift se detiene con error.

Uso (desde la raíz del repositorio):  python3 asiste/aplicar_marca.py
"""
import os
import shutil
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

APP = "SacfinProAsiste"          # sin espacios: Windows lo usa en «sc create»
SERVIDOR = "179.236.225.18"       # servidor propio (hbbs/hbbr) en el VPS
LLAVE = "lWJX7LpPqUsczyyhvRa7sqrdWMR+yRDHZkNzldA73rk="
FUENTE = "https://github.com/ghylo-owner/sacfinpro-asiste"
AZUL = "005FA4"
DOMINIO = "ia.ghylo.net"           # mismo VPS; Caddy lleva /ws/id y /ws/relay a hbbs y hbbr
API = "https://ia.ghylo.net/asiste"   # historial de conexiones (soporte_ia/asiste/api)

TEXTOS = [
    ("libs/hbb_common/src/config.rs",
     'RwLock::new("RustDesk".to_owned())', f'RwLock::new("{APP}".to_owned())'),
    ("libs/hbb_common/src/config.rs",
     'RwLock::new("com.carriez".to_owned())', 'RwLock::new("com.sacfinpro".to_owned())'),
    ("libs/hbb_common/src/config.rs",
     '&["rs-ny.rustdesk.com"]', f'&["{SERVIDOR}"]'),
    ("libs/hbb_common/src/config.rs",
     '"OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw="', f'"{LLAVE}"'),
    ("flutter/windows/runner/main.cpp",
     'std::wstring app_name = L"RustDesk";', f'std::wstring app_name = L"{APP}";'),
    ("flutter/windows/runner/Runner.rc",
     'VALUE "CompanyName", "Purslane Tech Pte. Ltd."', 'VALUE "CompanyName", "SacfinPro"'),
    ("flutter/windows/runner/Runner.rc",
     'VALUE "FileDescription", "RustDesk Remote Desktop"', 'VALUE "FileDescription", "SacfinPro Asiste - soporte remoto"'),
    ("flutter/windows/runner/Runner.rc",
     'VALUE "LegalCopyright", "Copyright © 2026 Purslane Tech Pte. Ltd. All rights reserved."',
     'VALUE "LegalCopyright", "SacfinPro Asiste, basado en RustDesk (c) Purslane Tech Pte. Ltd., licencia AGPL-3.0"'),
    ("flutter/windows/runner/Runner.rc",
     'VALUE "ProductName", "RustDesk"', 'VALUE "ProductName", "SacfinPro Asiste"'),
    ("flutter/lib/common.dart",
     'static const Color accent = Color(0xFF0071FF);', f'static const Color accent = Color(0xFF{AZUL});'),
    ("flutter/lib/common.dart",
     'static const Color accent50 = Color(0x770071FF);', f'static const Color accent50 = Color(0x77{AZUL});'),
    ("flutter/lib/common.dart",
     'static const Color accent80 = Color(0xAA0071FF);', f'static const Color accent80 = Color(0xAA{AZUL});'),
    ("flutter/lib/desktop/pages/desktop_setting_page.dart",
     "decoration: const BoxDecoration(color: Color(0xFF2c8cff)),",
     f"decoration: const BoxDecoration(color: Color(0xFF{AZUL})),"),
    ("flutter/lib/desktop/pages/desktop_setting_page.dart",
     "'Copyright © ${DateTime.now().toString().substring(0, 4)} Purslane Tech Pte. Ltd.\\n$license',",
     "'SacfinPro Asiste se basa en RustDesk.\\nCopyright © ${DateTime.now().toString().substring(0, 4)} Purslane Tech Pte. Ltd.\\n$license\\nCódigo fuente: "
     + FUENTE + "',"),
    ("flutter/lib/desktop/pages/desktop_setting_page.dart",
     "launchUrlString('https://rustdesk.com');", f"launchUrlString('{FUENTE}');"),
    # Lanzador autoextraíble (lo que el usuario ve como .exe)
    ("libs/portable/Cargo.toml",
     'description = "RustDesk Remote Desktop"', 'description = "SacfinPro Asiste - soporte remoto"'),
    ("libs/portable/Cargo.toml",
     'LegalCopyright = "Copyright © 2026 Purslane Tech Pte. Ltd. All rights reserved."',
     'LegalCopyright = "SacfinPro Asiste, basado en RustDesk (c) Purslane Tech Pte. Ltd., licencia AGPL-3.0"'),
    ("libs/portable/Cargo.toml",
     'ProductName = "RustDesk"', 'ProductName = "SacfinPro Asiste"'),
    ("libs/portable/Cargo.toml",
     'OriginalFilename = "rustdesk.exe"', f'OriginalFilename = "{APP}.exe"'),
    ("libs/portable/Cargo.toml",
     'FileDescription = "RustDesk Remote Desktop"', 'FileDescription = "SacfinPro Asiste - soporte remoto"'),
    # 1.1.0: ID propio. RustDesk arma el ID con la tarjeta de red; sin esto, Asiste y un
    # RustDesk oficial en la misma PC tienen el mismo ID y el servidor confunde a cuál entregar.
    ("libs/hbb_common/src/config.rs",
     "                }\n                id &= 0x1FFFFFFF;\n",
     "                }\n                id ^= 0x0A5F_1C3E; // SacfinPro Asiste: ID distinto del de RustDesk\n                id &= 0x1FFFFFFF;\n"),
    # 1.1.0: historial de conexiones incorporado (antes se ponía a mano «api-server»)
    ("src/common.rs",
     '    "https://admin.rustdesk.com".to_owned()\n}', f'    "{API}".to_owned()\n}}'),
    # 1.1.0: sin el aviso «configure su propio servidor» (ya usamos el nuestro)
    ("flutter/lib/desktop/pages/connection_page.dart",
     "            if (!isIncomingOnly) setupServerWidget(),\n",
     "            // SacfinPro Asiste: sin aviso de servidor propio\n"),
    # 1.7.0: red restringida. El servidor va por IP y RustDesk usaría ws://IP:21118 (cerrado y sin cifrar);
    # así todo sale por wss en el 443. Otros servidores siguen igual.
    ("libs/hbb_common/src/websocket.rs",
     "    };\n\n    let (address, is_domain) = if crate::is_ip_str(endpoint) {",
     f'''    }};

    if endpoint_host == "{SERVIDOR}" {{
        return format!("wss://{DOMINIO}/ws/{{}}", if relay {{ "relay" }} else {{ "id" }});
    }}

    let (address, is_domain) = if crate::is_ip_str(endpoint) {{'''),
]

ARCHIVOS = [
    ("asiste/marca/icon.png", "res/icon.png"),
    ("asiste/marca/icon.png", "res/mac-icon.png"),
    ("asiste/marca/32x32.png", "res/32x32.png"),
    ("asiste/marca/64x64.png", "res/64x64.png"),
    ("asiste/marca/128x128.png", "res/128x128.png"),
    ("asiste/marca/256x256.png", "res/128x128@2x.png"),
    ("asiste/marca/icon.ico", "res/icon.ico"),
    ("asiste/marca/tray-icon.ico", "res/tray-icon.ico"),
    ("asiste/marca/icon.ico", "flutter/windows/runner/resources/app_icon.ico"),
    ("asiste/marca/icon256.png", "flutter/assets/icon.png"),
    ("asiste/marca/logo.png", "flutter/assets/logo.png"),
    ("asiste/marca/isotipo.png", "flutter/assets/isotipo.png"),   # 1.2.0: logo animado de la portada
]


def main():
    pendientes = aplicados = 0
    errores = []
    for ruta, viejo, nuevo in TEXTOS:
        p = os.path.join(RAIZ, ruta)
        with open(p, encoding="utf-8") as f:
            txt = f.read()
        if nuevo in txt and viejo not in txt:
            aplicados += 1
            continue
        n = txt.count(viejo)
        if n != 1:
            errores.append(f"DRIFT {ruta}: se esperaba 1 vez «{viejo[:60]}», hay {n}")
            continue
        with open(p, "w", encoding="utf-8", newline="") as f:
            f.write(txt.replace(viejo, nuevo))
        pendientes += 1
        print(f"aplicado  {ruta}: {viejo[:50]}")
    for origen, destino in ARCHIVOS:
        o, d = os.path.join(RAIZ, origen), os.path.join(RAIZ, destino)
        if os.path.exists(d) and open(o, "rb").read() == open(d, "rb").read():
            aplicados += 1
            continue
        shutil.copyfile(o, d)
        pendientes += 1
        print(f"copiado   {destino}")
    for e in errores:
        print(e)
    print(f"resumen: {pendientes} aplicados ahora, {aplicados} ya estaban, {len(errores)} drift")
    return 1 if errores else 0


if __name__ == "__main__":
    sys.exit(main())
