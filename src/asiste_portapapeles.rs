//! Asiste: archivos soltados sobre la pantalla remota.
//!
//! Al soltar archivos del Explorador del técnico sobre la ventana de la sesión, Flutter llama a
//! `poner_archivos` para dejarlos en el portapapeles de Windows (CF_HDROP, como un Ctrl+C del
//! Explorador). La sincronización de portapapeles de Asiste los anuncia al equipo remoto, y la
//! página remota hace clic donde se soltó y envía Ctrl+V. Es la misma vía de copiar y pegar que
//! se midió el 11/12/2026: los datos solo viajan cuando el equipo remoto los pide.

#[cfg(windows)]
mod win {
    use std::ffi::c_void;

    const CF_HDROP: u32 = 15;
    const GMEM_MOVEABLE: u32 = 0x0002;
    const GMEM_ZEROINIT: u32 = 0x0040;
    const DROPEFFECT_COPY: u32 = 1;

    #[repr(C)]
    struct DropFiles {
        p_files: u32,
        pt_x: i32,
        pt_y: i32,
        f_nc: i32,
        f_wide: i32,
    }

    #[link(name = "user32")]
    extern "system" {
        fn OpenClipboard(hwnd: *mut c_void) -> i32;
        fn EmptyClipboard() -> i32;
        fn CloseClipboard() -> i32;
        fn SetClipboardData(format: u32, mem: *mut c_void) -> *mut c_void;
        fn RegisterClipboardFormatW(name: *const u16) -> u32;
    }

    #[link(name = "kernel32")]
    extern "system" {
        fn GlobalAlloc(flags: u32, bytes: usize) -> *mut c_void;
        fn GlobalLock(mem: *mut c_void) -> *mut c_void;
        fn GlobalUnlock(mem: *mut c_void) -> i32;
        fn GlobalFree(mem: *mut c_void) -> *mut c_void;
    }

    unsafe fn bloque(bytes: &[u8]) -> Option<*mut c_void> {
        let mem = GlobalAlloc(GMEM_MOVEABLE | GMEM_ZEROINIT, bytes.len());
        if mem.is_null() {
            return None;
        }
        let p = GlobalLock(mem) as *mut u8;
        if p.is_null() {
            GlobalFree(mem);
            return None;
        }
        std::ptr::copy_nonoverlapping(bytes.as_ptr(), p, bytes.len());
        GlobalUnlock(mem);
        Some(mem)
    }

    /// Contenido de CF_HDROP: DROPFILES y las rutas en UTF-16, cada una terminada en 0, más un 0 final.
    pub(super) fn hdrop(rutas: &[String]) -> Vec<u8> {
        let mut texto: Vec<u16> = Vec::new();
        for r in rutas {
            texto.extend(r.encode_utf16());
            texto.push(0);
        }
        texto.push(0);
        let cab = std::mem::size_of::<DropFiles>();
        let mut out = Vec::with_capacity(cab + texto.len() * 2);
        let df = DropFiles {
            p_files: cab as u32,
            pt_x: 0,
            pt_y: 0,
            f_nc: 0,
            f_wide: 1,
        };
        out.extend_from_slice(&df.p_files.to_le_bytes());
        out.extend_from_slice(&df.pt_x.to_le_bytes());
        out.extend_from_slice(&df.pt_y.to_le_bytes());
        out.extend_from_slice(&df.f_nc.to_le_bytes());
        out.extend_from_slice(&df.f_wide.to_le_bytes());
        for u in texto {
            out.extend_from_slice(&u.to_le_bytes());
        }
        out
    }

    pub(super) fn poner(rutas: &[String]) -> bool {
        let datos = hdrop(rutas);
        unsafe {
            // Otro programa puede tener el portapapeles abierto un instante.
            let mut abierto = false;
            for _ in 0..10 {
                if OpenClipboard(std::ptr::null_mut()) != 0 {
                    abierto = true;
                    break;
                }
                std::thread::sleep(std::time::Duration::from_millis(30));
            }
            if !abierto {
                return false;
            }
            let mut ok = EmptyClipboard() != 0;
            if ok {
                ok = match bloque(&datos) {
                    Some(mem) => {
                        if SetClipboardData(CF_HDROP, mem).is_null() {
                            GlobalFree(mem);
                            false
                        } else {
                            true
                        }
                    }
                    None => false,
                };
            }
            if ok {
                // «Preferred DropEffect» = copiar, para que el Explorador remoto copie y no mueva.
                let nombre: Vec<u16> = "Preferred DropEffect\0".encode_utf16().collect();
                let fmt = RegisterClipboardFormatW(nombre.as_ptr());
                if fmt != 0 {
                    if let Some(mem) = bloque(&DROPEFFECT_COPY.to_le_bytes()) {
                        if SetClipboardData(fmt, mem).is_null() {
                            GlobalFree(mem);
                        }
                    }
                }
            }
            CloseClipboard();
            ok
        }
    }
}

/// Deja `rutas` (archivos o carpetas del equipo del técnico) en el portapapeles, como un Ctrl+C del
/// Explorador. Devuelve `false` si no hay rutas válidas o el portapapeles no se pudo abrir.
pub fn poner_archivos(rutas: Vec<String>) -> bool {
    let rutas: Vec<String> = rutas
        .into_iter()
        .filter(|r| !r.trim().is_empty() && std::path::Path::new(r).exists())
        .collect();
    if rutas.is_empty() {
        return false;
    }
    #[cfg(windows)]
    {
        win::poner(&rutas)
    }
    #[cfg(not(windows))]
    {
        false
    }
}

#[cfg(all(test, windows))]
mod pruebas {
    #[test]
    fn hdrop_tiene_cabecera_y_rutas_en_utf16() {
        let d = super::win::hdrop(&["C:\\a.txt".into(), "D:\\ñ".into()]);
        assert_eq!(u32::from_le_bytes(d[0..4].try_into().unwrap()), 20);
        assert_eq!(i32::from_le_bytes(d[16..20].try_into().unwrap()), 1);
        let texto: Vec<u16> = d[20..]
            .chunks(2)
            .map(|c| u16::from_le_bytes([c[0], c[1]]))
            .collect();
        assert_eq!(String::from_utf16(&texto).unwrap(), "C:\\a.txt\0D:\\ñ\0\0");
    }
}
