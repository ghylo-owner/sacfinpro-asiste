// SacfinPro Asiste 1.4.1: salud del equipo para el monitoreo del soporte.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.
//
// Cada hora (la primera vez al minuto de abrir) mide disco del sistema, SQL Server (instancias automáticas o en
// marcha), impresoras y hora de encendido con las funciones de Windows (sin lanzar programas: no aparece ninguna
// ventana en la pantalla del cliente) y lo envía a la API de Asiste con el id y el uuid de este equipo. También reenvía, ya verificado, el
// contexto que dejó SACFINPRO en %APPDATA%\SacfinProAsiste\contexto.json (empresa, estación, versión, ticket,
// último respaldo). No envía claves, archivos ni pantallas.

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import '../models/platform_model.dart';

const String _kApiPorDefecto = 'https://ia.ghylo.net/asiste';

class AsisteSalud {
  static Timer? _reloj;
  static bool _midiendo = false;

  static void iniciar() {
    if (!Platform.isWindows || _reloj != null) return;
    Future.delayed(const Duration(minutes: 1), medirYEnviar);
    _reloj = Timer.periodic(const Duration(hours: 1), (_) => medirYEnviar());
  }

  static String _base() {
    var base = bind.mainGetOptionSync(key: 'api-server').trim();
    if (!base.startsWith('http')) base = _kApiPorDefecto;
    return base.endsWith('/') ? base.substring(0, base.length - 1) : base;
  }

  static Directory? _carpeta() {
    final appdata = Platform.environment['APPDATA'];
    if (appdata == null || appdata.isEmpty) return null;
    return Directory('$appdata\\SacfinProAsiste');
  }

  // Instancias de SQL Server: «MSSQLSERVER» o «MSSQL$NOMBRE»; se informan las automáticas o en marcha.
  static bool _esSql(String n) =>
      n.toUpperCase() == 'MSSQLSERVER' || n.toUpperCase().startsWith(r'MSSQL$');

  static String _estadoServicio(int s) =>
      const {1: 'Stopped', 2: 'StartPending', 3: 'StopPending', 4: 'Running', 7: 'Paused'}[s] ?? 'Estado $s';

  /// Mide con las funciones de Windows, sin lanzar ningún programa (no aparece ninguna ventana).
  static Map<String, dynamic> medirEquipo() {
    final r = <String, dynamic>{};
    final unidad = '${Platform.environment['SystemDrive'] ?? 'C:'}\\';
    try {
      final ruta = unidad.toNativeUtf16();
      final libre = calloc<Uint64>(), total = calloc<Uint64>(), todo = calloc<Uint64>();
      if (GetDiskFreeSpaceEx(ruta, libre, total, todo) != 0) {
        r['disco_libre_gb'] = (libre.value / 1073741824 * 100).round() / 100;
        r['disco_total_gb'] = (total.value / 1073741824 * 100).round() / 100;
      }
      free(ruta);
      free(libre);
      free(total);
      free(todo);
    } catch (_) {}
    try {
      final scm = OpenSCManager(nullptr, nullptr, SC_MANAGER_ENUMERATE_SERVICE | SC_MANAGER_CONNECT);
      if (scm != 0) {
        final necesita = calloc<Uint32>(), cuantos = calloc<Uint32>(), reanudar = calloc<Uint32>();
        // SC_ENUM_PROCESS_INFO = 0, SERVICE_WIN32 = 0x30, SERVICE_STATE_ALL = 3
        EnumServicesStatusEx(scm, 0, 0x30, 3, nullptr, 0, necesita, cuantos, reanudar, nullptr);
        final tam = necesita.value;
        final lista = <String>[];
        if (tam > 0) {
          final buf = calloc<Uint8>(tam);
          reanudar.value = 0;
          if (EnumServicesStatusEx(scm, 0, 0x30, 3, buf, tam, necesita, cuantos, reanudar, nullptr) != 0) {
            final items = buf.cast<ENUM_SERVICE_STATUS_PROCESS>();
            for (var k = 0; k < cuantos.value; k++) {
              final e = (items + k).ref;
              final nombre = e.lpServiceName.toDartString();
              if (!_esSql(nombre)) continue;
              final estado = e.ServiceStatusProcess.dwCurrentState;
              var auto = false;
              final h = OpenService(scm, e.lpServiceName, 0x0001); // SERVICE_QUERY_CONFIG
              if (h != 0) {
                final n2 = calloc<Uint32>();
                QueryServiceConfig(h, nullptr, 0, n2);
                if (n2.value > 0) {
                  final cfg = calloc<Uint8>(n2.value);
                  if (QueryServiceConfig(h, cfg.cast(), n2.value, n2) != 0) {
                    auto = cfg.cast<QUERY_SERVICE_CONFIG>().ref.dwStartType == 2;
                  }
                  free(cfg);
                }
                free(n2);
                CloseServiceHandle(h);
              }
              if (auto || estado == 4) lista.add('$nombre: ${_estadoServicio(estado)}');
            }
          }
          free(buf);
        }
        r['sql_estado'] = lista.join('; ');
        free(necesita);
        free(cuantos);
        free(reanudar);
        CloseServiceHandle(scm);
      }
    } catch (_) {}
    try {
      final necesita = calloc<Uint32>(), cuantos = calloc<Uint32>();
      const banderas = PRINTER_ENUM_LOCAL | PRINTER_ENUM_CONNECTIONS;
      EnumPrinters(banderas, nullptr, 4, nullptr, 0, necesita, cuantos);
      if (necesita.value > 0) {
        final buf = calloc<Uint8>(necesita.value);
        if (EnumPrinters(banderas, nullptr, 4, buf, necesita.value, necesita, cuantos) != 0) {
          r['impresoras'] = cuantos.value;
        }
        free(buf);
      } else {
        r['impresoras'] = 0;
      }
      free(necesita);
      free(cuantos);
    } catch (_) {}
    try {
      final c = calloc<Int64>(), f = calloc<Int64>();
      if (QueryPerformanceCounter(c) != 0 && QueryPerformanceFrequency(f) != 0 && f.value > 0) {
        final ms = c.value * 1000 ~/ f.value;
        r['arranque'] = DateTime.now().subtract(Duration(milliseconds: ms)).toUtc().toIso8601String();
      }
      free(c);
      free(f);
    } catch (_) {}
    return r;
  }

  static Future<Map<String, dynamic>> _contexto(Directory carpeta) async {
    try {
      final f = File('${carpeta.path}\\contexto.json');
      if (!await f.exists()) return {};
      // Contexto de más de 30 días: la estación pudo cambiar de empresa o de versión.
      if (DateTime.now().difference(await f.lastModified()).inDays > 30) return {};
      final v = jsonDecode(await f.readAsString());
      return v is Map<String, dynamic> ? v : {};
    } catch (_) {
      return {};
    }
  }

  static Future<void> _post(String ruta, Map<String, dynamic> cuerpo) async {
    final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await cliente.postUrl(Uri.parse('${_base()}$ruta'));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(cuerpo)));
      final res = await req.close().timeout(const Duration(seconds: 15));
      await res.drain<void>();
    } finally {
      cliente.close(force: true);
    }
  }

  static Future<void> medirYEnviar() async {
    if (_midiendo) return;
    _midiendo = true;
    try {
      final carpeta = _carpeta();
      if (carpeta == null || !await carpeta.exists()) return;
      final id = (await bind.mainGetMyId()).replaceAll(' ', '');
      final uuid = await bind.mainGetUuid();
      if (id.isEmpty || uuid.isEmpty) return;
      final ctx = await _contexto(carpeta);
      if (ctx.isNotEmpty) {
        await _post('/api/asiste/contexto', {...ctx, 'id': id, 'uuid': uuid});
      }
      final salud = medirEquipo();
      await _post('/api/asiste/salud', {
        ...salud,
        'id': id,
        'uuid': uuid,
        if (ctx['version'] != null) 'version_sacfin': ctx['version'],
        if (ctx['respaldo'] != null) 'respaldo': ctx['respaldo'],
      });
    } catch (_) {
      // Sin internet o servidor caído: se vuelve a intentar en la próxima hora.
    } finally {
      _midiendo = false;
    }
  }
}
