// SacfinPro Asiste 1.2: conecta la portada del cliente con los datos del motor.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../common.dart';
import '../common/widgets/peer_tab_page.dart';
import '../models/platform_model.dart';
import '../models/server_model.dart';
import 'asiste_portada_vista.dart';
import 'asiste_ui.dart';

const String _kOpcionModoTecnico = 'asiste-modo-tecnico';
const String _kApiPorDefecto = 'https://ia.ghylo.net/asiste';

/// Verdadero: se ve la pantalla de RustDesk para el técnico (conectar a otro equipo).
/// Falso: la portada del cliente. Se recuerda en este equipo.
final RxBool asisteModoTecnico =
    (bind.mainGetLocalOption(key: _kOpcionModoTecnico) == 'Y').obs;

void asisteCambiarModo(bool tecnico) {
  asisteModoTecnico.value = tecnico;
  bind.mainSetLocalOption(key: _kOpcionModoTecnico, value: tecnico ? 'Y' : '');
}

/// Pide al servidor de Asiste el historial de soporte de este equipo.
/// El servidor solo responde si el uuid coincide con el que este equipo le envía en sysinfo.
Future<List<AsisteSesion>> asisteLeerHistorial() async {
  var base = bind.mainGetOptionSync(key: 'api-server').trim();
  if (!base.startsWith('http')) base = _kApiPorDefecto;
  if (base.endsWith('/')) base = base.substring(0, base.length - 1);
  final id = (await bind.mainGetMyId()).replaceAll(' ', '');
  final uuid = await bind.mainGetUuid();
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req =
        await cliente.postUrl(Uri.parse('$base/api/asiste/mis-sesiones'));
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode({'id': id, 'uuid': uuid}));
    final res = await req.close().timeout(const Duration(seconds: 10));
    final cuerpo = await res.transform(utf8.decoder).join();
    if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
    return (jsonDecode(cuerpo) as List)
        .whereType<Map<String, dynamic>>()
        .map(AsisteSesion.desdeJson)
        .toList();
  } finally {
    cliente.close(force: true);
  }
}

class AsistePortada extends StatefulWidget {
  const AsistePortada({Key? key}) : super(key: key);

  @override
  State<AsistePortada> createState() => _AsistePortadaState();
}

class _AsistePortadaState extends State<AsistePortada> {
  List<AsisteSesion>? _sesiones;
  String? _error;
  Timer? _reloj;
  int _clientesAntes = 0;

  @override
  void initState() {
    super.initState();
    _actualizar();
    _reloj = Timer.periodic(const Duration(seconds: 60), (_) => _actualizar());
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _actualizar() async {
    try {
      final l = await asisteLeerHistorial();
      if (mounted)
        setState(() {
          _sesiones = l;
          _error = null;
        });
    } catch (_) {
      // El servidor aún no conoce este equipo (recién instalado) o no hay internet.
      if (mounted)
        setState(() {
          _sesiones ??= const [];
          _error =
              'El historial aparecerá cuando el equipo se registre en el servidor.';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: gFFI.serverModel,
      child: Consumer<ServerModel>(builder: (context, model, _) {
        final deUnUso = model.approveMode != 'click' &&
            model.verificationMethod != kUsePermanentPassword;
        // Al terminar una sesión, se actualiza el historial.
        final n = model.clients.length;
        if (n < _clientesAntes) {
          Future.delayed(const Duration(seconds: 3), _actualizar);
        }
        _clientesAntes = n;
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: model.serverId,
          builder: (context, id, _) => ValueListenableBuilder<TextEditingValue>(
            valueListenable: model.serverPasswd,
            builder: (context, clave, _) {
              final texto =
                  'Mi código de soporte SacfinPro Asiste: ${asisteAgruparCodigo(id.text)}'
                  '${deUnUso ? '\nClave: ${clave.text}' : ''}';
              return AsistePortadaVista(
                codigo: id.text,
                clave: clave.text,
                claveDeUnUso: deUnUso,
                estado: const AsisteEstado(),
                version: kAsisteVersion,
                // Quieto mientras alguien está conectado: no gasta ancho de banda.
                animar: model.clients.isEmpty,
                alCopiar: () {
                  Clipboard.setData(ClipboardData(text: texto));
                  showToast(translate('Copied'));
                },
                alWhatsApp: () => launchUrlString(
                    'https://wa.me/?text=${Uri.encodeComponent(texto)}',
                    mode: LaunchMode.externalApplication),
                alNuevaClave: () => bind.mainUpdateTemporaryPassword(),
                alPedirAyuda: () => launchUrlString(asisteUrlAyuda()),
                alSoyTecnico: () => asisteCambiarModo(true),
                alCodigoFuente: () => launchUrlString(kAsisteFuente),
                panelInferior: AsistePanelInferior(
                  sesiones: _sesiones,
                  error: _error,
                  alActualizar: _actualizar,
                  equipos: const PeerTabPage(),
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
