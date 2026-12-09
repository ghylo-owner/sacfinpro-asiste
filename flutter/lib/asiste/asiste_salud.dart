// SacfinPro Asiste 1.4: salud del equipo para el monitoreo del soporte.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.
//
// Cada hora (la primera vez al minuto de abrir) mide disco del sistema, SQL Server (instancias automáticas o en
// marcha), impresoras y hora de encendido con un PowerShell sin ventana (modo desacoplado: no aparece ninguna consola en la pantalla del
// cliente) y lo envía a la API de Asiste con el id y el uuid de este equipo. También reenvía, ya verificado, el
// contexto que dejó SACFINPRO en %APPDATA%\SacfinProAsiste\contexto.json (empresa, estación, versión, ticket,
// último respaldo). No envía claves, archivos ni pantallas.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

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

  static const String _script = r'''
$ErrorActionPreference = 'SilentlyContinue'
$r = [ordered]@{}
$d = New-Object IO.DriveInfo($env:SystemDrive)
if ($d.IsReady) { $r.disco_libre_gb = [math]::Round($d.AvailableFreeSpace / 1GB, 2); $r.disco_total_gb = [math]::Round($d.TotalSize / 1GB, 2) }
$s = @(Get-Service -Name 'MSSQLSERVER', 'MSSQL$*' | Where-Object { $_.StartType -eq 'Automatic' -or $_.Status -eq 'Running' } | ForEach-Object { "$($_.Name): $($_.Status)" })
$r.sql_estado = ($s -join '; ')
$p = @(Get-Printer)
$r.impresoras = $p.Count
$r.arranque = [DateTime]::Now.AddSeconds(-[Diagnostics.Stopwatch]::GetTimestamp() / [Diagnostics.Stopwatch]::Frequency).ToString('o')
[IO.File]::WriteAllText($args[0] + '.tmp', ($r | ConvertTo-Json -Compress), (New-Object Text.UTF8Encoding $false))
Move-Item -LiteralPath ($args[0] + '.tmp') -Destination $args[0] -Force
''';

  /// Mide con PowerShell desacoplado y espera el archivo de resultado (máximo 90 s).
  static Future<Map<String, dynamic>> _medir(Directory carpeta) async {
    final ps1 = File('${carpeta.path}\\salud.ps1');
    final salida = File('${carpeta.path}\\salud.json');
    await ps1.writeAsString(_script);
    if (await salida.exists()) await salida.delete();
    await Process.start(
        'powershell.exe',
        [
          '-NoProfile',
          '-NonInteractive',
          '-ExecutionPolicy',
          'Bypass',
          '-WindowStyle',
          'Hidden',
          '-File',
          ps1.path,
          salida.path
        ],
        mode: ProcessStartMode.detached);
    for (var i = 0; i < 90; i++) {
      await Future.delayed(const Duration(seconds: 1));
      if (await salida.exists()) {
        try {
          final v = jsonDecode(await salida.readAsString());
          if (v is Map<String, dynamic>) return v;
        } catch (_) {}
      }
    }
    return {};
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
      final salud = await _medir(carpeta);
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
