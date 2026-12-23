// SacfinPro Asiste 1.7: borrado de grabaciones vencidas (sin el motor, para poder probarlo).
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'dart:io';

final RegExp _nombreGrabacion =
    RegExp(r'^(incoming|outgoing)_.+\.(webm|mp4)$', caseSensitive: false);

/// Borra las grabaciones con más de [dias] días. Devuelve cuántas borró.
Future<int> asisteLimpiarGrabaciones(Directory carpeta, int dias,
    {DateTime? ahora}) async {
  if (dias <= 0 || !await carpeta.exists()) return 0;
  final limite = (ahora ?? DateTime.now()).subtract(Duration(days: dias));
  var borradas = 0;
  await for (final e in carpeta.list(followLinks: false)) {
    if (e is! File) continue;
    if (!_nombreGrabacion.hasMatch(e.uri.pathSegments.last)) continue;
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
