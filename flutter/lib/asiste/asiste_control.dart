// SacfinPro Asiste: control por IA (servidor local para el agente de soporte).
//
// Ventana principal: servidor HTTP solo en 127.0.0.1 con token; se activa con la opción
// local «asiste-control-ia» = Y. Escribe %APPDATA%\SacfinProAsiste\control_ia.json
// (puerto y token) para el puente MCP. Las órdenes de una sesión se envían a la ventana
// remota que la tiene abierta; allí se ejecutan con la misma sesión del técnico, así que el
// cliente sigue aprobando la conexión y los permisos en su ventana.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dash_chat_2/dash_chat_2.dart';
import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../common.dart';
import '../common/shared_state.dart';
import '../consts.dart';
import '../models/chat_model.dart';
import '../models/model.dart';
import '../models/platform_model.dart';
import '../utils/multi_window_manager.dart';
import 'asiste_control_ganchos.dart';

export 'asiste_control_ganchos.dart';

const int _kPuertoPorDefecto = 21120;

class AsisteControlIA {
  AsisteControlIA._();

  static HttpServer? _servidor;
  static String _token = '';

  static bool get activo => _servidor != null;
  static int get puerto => _servidor?.port ?? 0;

  static bool get habilitado =>
      bind.mainGetLocalOption(key: kAsisteOpcionControlIA) == 'Y';

  static File _archivo() {
    final base = Platform.environment['APPDATA'] ?? Directory.systemTemp.path;
    return File('$base${Platform.pathSeparator}SacfinProAsiste'
        '${Platform.pathSeparator}control_ia.json');
  }

  /// Último error al abrir el servidor (se muestra en la portada).
  static String ultimoError = '';
  static Future<void>? _iniciando;

  /// Arranca el servidor si la opción está activa. Se puede llamar varias veces.
  /// [forzar] no consulta la opción guardada (la acaba de activar el técnico).
  static Future<void> iniciar({bool forzar = false}) {
    if (_servidor != null || !Platform.isWindows) return Future.value();
    if (!forzar && !habilitado) return Future.value();
    // Portada e interruptor pueden pedirlo a la vez: un solo arranque.
    return _iniciando ??= _arrancar().whenComplete(() => _iniciando = null);
  }

  static Future<void> _arrancar() async {
    final r = Random.secure();
    _token = List.generate(32, (_) => r.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    HttpServer? s;
    try {
      s = await HttpServer.bind(
          InternetAddress.loopbackIPv4, _kPuertoPorDefecto,
          shared: false);
    } catch (_) {
      try {
        s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      } catch (e) {
        ultimoError = 'no se pudo abrir el puerto: $e';
        debugPrint('Asiste control IA: $ultimoError');
        return;
      }
    }
    _servidor = s;
    ultimoError = '';
    try {
      final f = _archivo();
      await f.parent.create(recursive: true);
      await f.writeAsString(jsonEncode({
        'puerto': s.port,
        'token': _token,
        'pid': pid,
        'inicio': DateTime.now().toIso8601String(),
      }));
    } catch (e) {
      ultimoError = 'no se pudo escribir control_ia.json: $e';
      debugPrint('Asiste control IA: $ultimoError');
    }
    s.listen(_atender, onError: (_) {});
  }

  static Future<void> detener() async {
    final s = _servidor;
    _servidor = null;
    await s?.close(force: true);
    try {
      final f = _archivo();
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  static Future<void> cambiar(bool activar) async {
    // mainSetLocalOption es asíncrona: sin await, iniciar() leía la opción todavía
    // vacía y no abría el puerto, aunque la portada ya mostraba «activo» (1.5.5).
    await bind.mainSetLocalOption(
        key: kAsisteOpcionControlIA, value: activar ? 'Y' : '');
    if (activar) {
      await iniciar(forzar: true);
    } else {
      await detener();
    }
  }

  static bool _tokenValido(HttpRequest req) {
    final h = req.headers.value('authorization') ?? '';
    final dado = h.startsWith('Bearer ') ? h.substring(7) : '';
    if (dado.length != _token.length || _token.isEmpty) return false;
    var dif = 0;
    for (var i = 0; i < dado.length; i++) {
      dif |= dado.codeUnitAt(i) ^ _token.codeUnitAt(i);
    }
    return dif == 0;
  }

  static Future<void> _atender(HttpRequest req) async {
    Map<String, dynamic> respuesta;
    var codigo = 200;
    try {
      if (req.method != 'POST' || req.uri.path != '/orden') {
        codigo = 404;
        respuesta = {'ok': false, 'error': 'ruta no válida'};
      } else if (!_tokenValido(req)) {
        codigo = 401;
        respuesta = {'ok': false, 'error': 'token no válido'};
      } else {
        final cuerpo = await utf8.decoder.bind(req).join();
        final orden = jsonDecode(cuerpo) as Map<String, dynamic>;
        respuesta = await _ejecutar(orden);
      }
    } catch (e) {
      codigo = 500;
      respuesta = {'ok': false, 'error': e.toString()};
    }
    req.response.statusCode = codigo;
    req.response.headers.contentType = ContentType.json;
    req.response.write(jsonEncode(respuesta));
    await req.response.close();
  }

  static Future<Map<String, dynamic>> _ejecutar(
      Map<String, dynamic> orden) async {
    final accion = '${orden['accion'] ?? ''}';
    final codigo = '${orden['codigo'] ?? ''}'.replaceAll(' ', '');
    switch (accion) {
      case 'estado':
        return {
          'ok': true,
          'mi_codigo': await bind.mainGetMyId(),
          'sesiones': await _sesionesAbiertas(),
        };
      case 'conectar':
        if (codigo.isEmpty) return {'ok': false, 'error': 'falta codigo'};
        final clave = '${orden['clave'] ?? ''}';
        await rustDeskWinManager.newRemoteDesktop(codigo,
            password: clave.isEmpty ? null : clave);
        return {
          'ok': true,
          'nota': 'Conexión pedida. Consulte «info» hasta que conectado sea '
              'verdadero; si el cliente debe aprobar, se verá en «aviso».'
        };
      default:
        if (codigo.isEmpty) return {'ok': false, 'error': 'falta codigo'};
        final r = await _enviarAVentana(orden..['codigo'] = codigo,
            Duration(seconds: accion == 'captura' ? 25 : 10));
        if (r == null) {
          return {
            'ok': false,
            'error': 'No hay una sesión abierta con $codigo. Use «conectar».'
          };
        }
        if (accion == 'captura' && r['ok'] == true && r['ruta'] != null) {
          final f = File('${r['ruta']}');
          final datos = await f.readAsBytes();
          try {
            await f.delete();
          } catch (_) {}
          r.remove('ruta');
          r['png_base64'] = base64Encode(datos);
        }
        return r;
    }
  }

  static Iterable<int> _ventanas() =>
      rustDeskWinManager.getActiveWindows().where((w) => w != kMainWindowId);

  static Future<List<String>> _sesionesAbiertas() async {
    final lista = <String>[];
    for (final w in _ventanas()) {
      try {
        final r = await DesktopMultiWindow.invokeMethod(
                w, kWindowEventGetRemoteList, null)
            .timeout(const Duration(seconds: 3));
        if (r is String && r.isNotEmpty) lista.addAll(r.split(','));
      } catch (_) {}
    }
    return lista;
  }

  static Future<Map<String, dynamic>?> _enviarAVentana(
      Map<String, dynamic> orden, Duration limite) async {
    for (final w in _ventanas()) {
      try {
        final r = await DesktopMultiWindow.invokeMethod(
                w, kAsisteControlMetodo, jsonEncode(orden))
            .timeout(limite);
        if (r is String && r.isNotEmpty) {
          return jsonDecode(r) as Map<String, dynamic>;
        }
      } catch (_) {}
    }
    return null;
  }
}

// ───────────────────────── Ventana remota ─────────────────────────

/// Ejecuta una orden del agente en la ventana remota. Devuelve null si esta ventana
/// no tiene la sesión pedida.
Future<String?> asisteControlEnVentana(
    String argumentos,
    FFI? Function(String codigo) buscar,
    void Function(String codigo) cerrar) async {
  final orden = jsonDecode(argumentos) as Map<String, dynamic>;
  final codigo = '${orden['codigo']}';
  final ffi = buscar(codigo);
  if (ffi == null) return null;
  try {
    return jsonEncode(await _ordenEnSesion(ffi, orden, () => cerrar(codigo)));
  } catch (e) {
    return jsonEncode({'ok': false, 'error': e.toString()});
  }
}

int _entero(dynamic v, [int defecto = 0]) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? defecto;

bool _verdad(dynamic v) => v == true || v == 'true' || v == 1;

Future<Map<String, dynamic>> _ordenEnSesion(
    FFI ffi, Map<String, dynamic> orden, VoidCallback cerrar) async {
  final s = ffi.sessionId;
  final pi = ffi.ffiModel.pi;
  final pantallas = pi.displays;

  int pantallaPedida() {
    var p = orden.containsKey('pantalla')
        ? _entero(orden['pantalla'])
        : pi.currentDisplay;
    if (p < 0 || p >= pantallas.length) p = 0;
    return p;
  }

  Future<void> raton(Map<String, String> m) =>
      bind.sessionSendMouse(sessionId: s, msg: jsonEncode(m));

  Future<void> moverA(int x, int y) async {
    final d = pantallas.isEmpty ? null : pantallas[pantallaPedida()];
    final ax = (d?.x ?? 0).toInt() + x;
    final ay = (d?.y ?? 0).toInt() + y;
    await raton({'x': '$ax', 'y': '$ay'});
  }

  if (!ffi.ffiModel.keyboard &&
      const [
        'clic',
        'arrastrar',
        'escribir',
        'tecla',
        'rueda',
        'mover',
        'bloquear_entrada',
        'enviar_archivos'
      ].contains(orden['accion'])) {
    return {
      'ok': false,
      'error': 'El cliente no dio permiso de teclado y mouse en esta sesión.'
    };
  }

  switch ('${orden['accion']}') {
    case 'info':
      return {
        'ok': true,
        'conectado': pi.isSet.isTrue && ffi.ffiModel.waitForFirstImage.isFalse,
        'equipo': pi.hostname,
        'usuario': pi.username,
        'sistema': pi.platform,
        'teclado_y_mouse': ffi.ffiModel.keyboard,
        'pantalla_actual': pi.currentDisplay,
        'pantallas': [
          for (final d in pantallas)
            {
              'x': d.x.toInt(),
              'y': d.y.toInt(),
              'ancho': d.width,
              'alto': d.height
            }
        ],
        'aviso': asisteUltimoAviso[s.toString()] ?? '',
        'permisos': ffi.ffiModel.permissions,
        'directa': ffi.ffiModel.direct,
        'grabando': ffi.recordingModel.start,
        'calidad': {
          'velocidad': ffi.qualityMonitorModel.data.speed,
          'cuadros_por_segundo': ffi.qualityMonitorModel.data.fps,
          'demora_ms': ffi.qualityMonitorModel.data.delay,
          'codec': ffi.qualityMonitorModel.data.codecFormat,
        },
      };
    case 'captura':
      final p = pantallaPedida();
      final ruta = '${Directory.systemTemp.path}${Platform.pathSeparator}'
          'asiste_ia_${DateTime.now().microsecondsSinceEpoch}.png';
      final espera = asistePedirCaptura(s.toString(), ruta);
      bind.sessionTakeScreenshot(sessionId: s, display: p);
      final r = await espera.listo.future.timeout(const Duration(seconds: 20),
          onTimeout: () {
        asisteTomarCaptura(s.toString());
        throw TimeoutException('El equipo remoto no envió la captura.');
      });
      final d = pantallas.isEmpty ? null : pantallas[p];
      return {
        'ok': true,
        'ruta': r,
        'pantalla': p,
        'ancho': d?.width ?? 0,
        'alto': d?.height ?? 0,
        'nota': 'Las coordenadas de clic son píxeles de esta imagen.'
      };
    case 'mover':
      await moverA(_entero(orden['x']), _entero(orden['y']));
      return {'ok': true};
    case 'clic':
      final boton = const ['left', 'right', 'wheel'].contains(orden['boton'])
          ? '${orden['boton']}'
          : 'left';
      await moverA(_entero(orden['x']), _entero(orden['y']));
      await Future.delayed(const Duration(milliseconds: 60));
      final veces = _verdad(orden['doble']) ? 2 : 1;
      for (var i = 0; i < veces; i++) {
        await raton({'type': 'down', 'buttons': boton});
        await Future.delayed(const Duration(milliseconds: 40));
        await raton({'type': 'up', 'buttons': boton});
        if (i + 1 < veces) {
          await Future.delayed(const Duration(milliseconds: 90));
        }
      }
      return {'ok': true};
    case 'arrastrar':
      await moverA(_entero(orden['x1']), _entero(orden['y1']));
      await raton({'type': 'down', 'buttons': 'left'});
      for (var i = 1; i <= 10; i++) {
        final x = _entero(orden['x1']) +
            (_entero(orden['x2']) - _entero(orden['x1'])) * i ~/ 10;
        final y = _entero(orden['y1']) +
            (_entero(orden['y2']) - _entero(orden['y1'])) * i ~/ 10;
        await Future.delayed(const Duration(milliseconds: 25));
        await moverA(x, y);
      }
      await raton({'type': 'up', 'buttons': 'left'});
      return {'ok': true};
    case 'rueda':
      await raton({'type': 'wheel', 'y': '${_entero(orden['pasos'], -1)}'});
      return {'ok': true};
    case 'escribir':
      bind.sessionInputString(sessionId: s, value: '${orden['texto'] ?? ''}');
      return {'ok': true};
    case 'tecla':
      final tecla = '${orden['tecla'] ?? ''}';
      if (tecla.isEmpty) return {'ok': false, 'error': 'falta tecla'};
      bind.sessionInputKey(
          sessionId: s,
          name: tecla,
          down: false,
          press: true,
          alt: _verdad(orden['alt']),
          ctrl: _verdad(orden['ctrl']),
          shift: _verdad(orden['shift']),
          command: _verdad(orden['win']));
      return {'ok': true};
    case 'ctrl_alt_supr':
      bind.sessionCtrlAltDel(sessionId: s);
      return {'ok': true};
    case 'cambiar_pantalla':
      final p = _entero(orden['pantalla'], -1);
      if (p < 0 || p >= pantallas.length) {
        return {'ok': false, 'error': 'pantalla fuera de rango'};
      }
      await openMonitorInTheSameTab(p, ffi, pi);
      return {'ok': true, 'pantalla': p};
    case 'chat':
      final texto = '${orden['texto'] ?? ''}'.trim();
      if (texto.isEmpty) return {'ok': false, 'error': 'falta texto'};
      await bind.sessionSendChat(sessionId: s, text: texto);
      ffi.chatModel.insertMessage(
          MessageKey(ffi.id, ChatModel.clientModeID),
          ChatMessage(
              user: ffi.chatModel.me, text: texto, createdAt: DateTime.now()));
      return {'ok': true};
    case 'leer_chat':
      final cuerpo =
          ffi.chatModel.messages[MessageKey(ffi.id, ChatModel.clientModeID)];
      final yo = ffi.chatModel.me.id;
      return {
        'ok': true,
        'mensajes': [
          for (final m in (cuerpo?.chatMessages ?? const <ChatMessage>[])
              .take(50)
              .toList()
              .reversed)
            {
              'de': m.user.id == yo ? 'tecnico' : 'cliente',
              'hora': m.createdAt.toIso8601String(),
              'texto': m.text
            }
        ],
      };
    case 'grabar':
      if (ffi.ffiModel.permissions['recording'] == false) {
        return {'ok': false, 'error': 'El cliente no permite grabar.'};
      }
      if (ffi.recordingModel.start != _verdad(orden['activar'])) {
        await ffi.recordingModel.toggle();
      }
      return {'ok': true};
    case 'bloquear_entrada':
      if (pi.platform != kPeerPlatformWindows ||
          ffi.ffiModel.permissions['block_input'] == false) {
        return {
          'ok': false,
          'error': 'El cliente no permite bloquear su teclado y mouse.'
        };
      }
      final bloquear = _verdad(orden['activar']);
      await bind.sessionToggleOption(
          sessionId: s, value: '${bloquear ? '' : 'un'}block-input');
      BlockInputState.find(ffi.id).value = bloquear;
      return {'ok': true};
    case 'reiniciar':
      if (!_verdad(orden['confirmado'])) {
        return {'ok': false, 'error': 'Falta la confirmación del técnico.'};
      }
      if (ffi.ffiModel.permissions['restart'] == false) {
        return {'ok': false, 'error': 'El cliente no permite reiniciar.'};
      }
      bind.sessionRestartRemoteDevice(sessionId: s);
      return {'ok': true};
    case 'enviar_archivos':
      final rutas = [
        for (final r in (orden['rutas'] as List? ?? const [])) '$r'
      ];
      if (rutas.isEmpty) return {'ok': false, 'error': 'faltan rutas'};
      for (final r in rutas) {
        if (FileSystemEntity.typeSync(r) == FileSystemEntityType.notFound) {
          return {'ok': false, 'error': 'No existe en este equipo: $r'};
        }
      }
      if (ffi.ffiModel.permissions['file'] == false) {
        return {'ok': false, 'error': 'El cliente no permite archivos.'};
      }
      if (!bind.mainAsistePonerArchivos(rutas: rutas)) {
        return {'ok': false, 'error': 'No se pudo usar el portapapeles.'};
      }
      // El equipo remoto debe recibir la lista antes del Ctrl+V.
      await Future.delayed(const Duration(milliseconds: 800));
      await moverA(_entero(orden['x']), _entero(orden['y']));
      await raton({'type': 'down', 'buttons': 'left'});
      await raton({'type': 'up', 'buttons': 'left'});
      await Future.delayed(const Duration(milliseconds: 150));
      bind.sessionInputKey(
          sessionId: s,
          name: 'VK_V',
          down: false,
          press: true,
          alt: false,
          ctrl: true,
          shift: false,
          command: false);
      return {'ok': true, 'enviados': rutas.length};
    case 'desconectar':
      cerrar();
      return {'ok': true};
  }
  return {'ok': false, 'error': 'acción desconocida: ${orden['accion']}'};
}
