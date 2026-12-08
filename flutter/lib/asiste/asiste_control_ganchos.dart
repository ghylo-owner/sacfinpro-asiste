// SacfinPro Asiste: ganchos del control por IA dentro del motor (sin dependencias del modelo).

import 'dart:async';

const String kAsisteControlMetodo = 'asiste_control';
const String kAsisteOpcionControlIA = 'asiste-control-ia';

/// Captura pedida por el agente: el aviso «screenshot» del motor se guarda en [ruta]
/// sin mostrar el diálogo de «Guardar como».
class AsisteCapturaEsperada {
  final String ruta;
  final Completer<String> listo = Completer<String>();
  AsisteCapturaEsperada(this.ruta);
}

final Map<String, AsisteCapturaEsperada> _capturas = {};

/// Último aviso (msgbox) de cada sesión: «esperando aprobación», «clave incorrecta»…
final Map<String, String> asisteUltimoAviso = {};

AsisteCapturaEsperada asistePedirCaptura(String sesion, String ruta) {
  final c = AsisteCapturaEsperada(ruta);
  _capturas[sesion] = c;
  return c;
}

AsisteCapturaEsperada? asisteTomarCaptura(String sesion) =>
    _capturas.remove(sesion);
