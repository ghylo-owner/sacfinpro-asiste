// SacfinPro Asiste 1.7: borrado de grabaciones vencidas (sin el motor, para poder probarlo).
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'dart:io';

final RegExp _nombreGrabacion =
    RegExp(r'^(incoming|outgoing)_.+\.(webm|mp4)$', caseSensitive: false);

// recording_dir (src/asiste_monitor.rs) guarda en <carpeta>\AAAA-MM\<equipo>.
final RegExp _nombreMes = RegExp(r'^\d{4}-\d{2}$');

/// Borra las grabaciones con más de [dias] días, en la carpeta y en sus subcarpetas
/// AAAA-MM\equipo (ninguna otra), y quita las que queden vacías. Devuelve cuántas borró.
Future<int> asisteLimpiarGrabaciones(Directory carpeta, int dias,
    {DateTime? ahora}) async {
  if (dias <= 0 || !await carpeta.exists()) return 0;
  final limite = (ahora ?? DateTime.now()).subtract(Duration(days: dias));

  Future<int> limpiar(Directory d) async {
    var borradas = 0;
    await for (final e in d.list(followLinks: false)) {
      if (e is! File || !_nombreGrabacion.hasMatch(_nombre(e))) continue;
      try {
        if ((await e.lastModified()).isBefore(limite)) {
          await e.delete();
          borradas++;
        }
      } catch (_) {
        // En uso o sin permiso: se intenta otra vez al día siguiente.
      }
    }
    return borradas;
  }

  var borradas = await limpiar(carpeta);
  for (final mes in await _subcarpetas(carpeta)) {
    if (!_nombreMes.hasMatch(_nombre(mes))) continue;
    var delMes = 0;
    for (final equipo in await _subcarpetas(mes)) {
      final n = await limpiar(equipo);
      if (n > 0) await _quitarSiVacia(equipo);
      delMes += n;
    }
    if (delMes > 0) await _quitarSiVacia(mes);
    borradas += delMes;
  }
  return borradas;
}

String _nombre(FileSystemEntity e) =>
    e.path.split(Platform.pathSeparator).last.split('/').last;

Future<List<Directory>> _subcarpetas(Directory d) async => [
      await for (final e in d.list(followLinks: false))
        if (e is Directory) e
    ];

Future<void> _quitarSiVacia(Directory d) async {
  try {
    await d.delete(); // sin «recursive»: falla si queda algo
  } catch (_) {}
}
