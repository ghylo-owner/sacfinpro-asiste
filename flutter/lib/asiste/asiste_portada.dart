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
import '../models/peer_model.dart';
import '../models/platform_model.dart';
import '../models/server_model.dart';
import 'asiste_portada_vista.dart';
import 'asiste_ui.dart';
import 'asiste_control.dart';
import 'asiste_salud.dart';
import 'asiste_grabaciones.dart';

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

/// Asiste 1.6.3: el técnico le pone nombre a un equipo que atendió. Se guarda en el servidor (el equipo lo toma en
/// su próxima consulta) y queda al momento en la lista de este técnico. Devuelve el error del servidor o null.
Future<String?> asisteAsignarNombre(String equipo, String nombre) async {
  var base = bind.mainGetOptionSync(key: 'api-server').trim();
  if (!base.startsWith('http')) base = _kApiPorDefecto;
  if (base.endsWith('/')) base = base.substring(0, base.length - 1);
  final id = (await bind.mainGetMyId()).replaceAll(' ', '');
  final uuid = await bind.mainGetUuid();
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req =
        await cliente.postUrl(Uri.parse('$base/api/asiste/nombre-tecnico'));
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode(
        {'id': id, 'uuid': uuid, 'equipo': equipo, 'nombre': nombre}));
    final res = await req.close().timeout(const Duration(seconds: 10));
    final cuerpo = await res.transform(utf8.decoder).join();
    if (res.statusCode == 200) return null;
    try {
      return (jsonDecode(cuerpo)['error'] ?? 'HTTP ${res.statusCode}').toString();
    } catch (_) {
      return 'HTTP ${res.statusCode}';
    }
  } catch (e) {
    return 'sin conexión con el servidor';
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
    AsisteControlIA.iniciar();
    AsisteSalud.iniciar();
    AsisteGrabaciones.iniciar();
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
        return Obx(() {
          final tecnico = asisteModoTecnico.value;
          return ValueListenableBuilder<TextEditingValue>(
            valueListenable: model.serverId,
            builder: (context, id, _) =>
                ValueListenableBuilder<TextEditingValue>(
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
                  alSoyTecnico: () => asisteCambiarModo(!tecnico),
                  modoTecnico: tecnico,
                  tarjetaTecnico: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AsisteTarjetaTecnico(
                        miCodigo: id.text,
                        estado: const AsisteEstado(),
                        alConectar: (codigo) => connect(context, codigo),
                        alArchivos: (codigo) =>
                            connect(context, codigo, isFileTransfer: true),
                      ),
                      const _InterruptorAgente(),
                    ],
                  ),
                  alCodigoFuente: () => launchUrlString(kAsisteFuente),
                  panelInferior: AsistePanelInferior(
                    key: ValueKey(tecnico),
                    pestanaInicial: tecnico ? 1 : 0,
                    sesiones: _sesiones,
                    error: _error,
                    alActualizar: _actualizar,
                    equipos: const _EquiposAsiste(),
                  ),
                );
              },
            ),
          );
        });
      }),
    );
  }
}

/// Equipos recientes y favoritos del motor, con su estado en línea, en la lista de Asiste.
class _EquiposAsiste extends StatefulWidget {
  const _EquiposAsiste({Key? key}) : super(key: key);

  @override
  State<_EquiposAsiste> createState() => _EquiposAsisteState();
}

class _EquiposAsisteState extends State<_EquiposAsiste> {
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    gFFI.recentPeersModel.addListener(_cambio);
    gFFI.favoritePeersModel.addListener(_cambio);
    gFFI.lanPeersModel.addListener(_cambio);
    bind.mainLoadRecentPeers();
    bind.mainLoadFavPeers();
    bind.mainLoadLanPeers();
    bind.mainDiscover();
    _reloj = Timer.periodic(const Duration(seconds: 30), (_) {
      _enLinea();
      bind.mainDiscover();
    });
    Future.delayed(const Duration(seconds: 2), _enLinea);
  }

  @override
  void dispose() {
    _reloj?.cancel();
    gFFI.recentPeersModel.removeListener(_cambio);
    gFFI.favoritePeersModel.removeListener(_cambio);
    gFFI.lanPeersModel.removeListener(_cambio);
    super.dispose();
  }

  void _cambio() {
    if (mounted) setState(() {});
  }

  void _enLinea() {
    final ids = {
      ...gFFI.favoritePeersModel.peers.map((p) => p.id),
      ...gFFI.recentPeersModel.peers.map((p) => p.id),
    }.toList();
    if (ids.isNotEmpty) bind.queryOnlines(ids: ids);
  }

  String _nombre(Peer p) {
    if (p.alias.isNotEmpty) return p.alias;
    // Nombre puesto por el cliente en Ajustes (el de Windows llega en minúsculas y sin espacios).
    if (p.hostname.contains(' ') || p.hostname != p.hostname.toLowerCase()) {
      return p.hostname;
    }
    if (p.username.isNotEmpty && p.hostname.isNotEmpty) {
      return '${p.username}@${p.hostname}';
    }
    return p.hostname.isNotEmpty ? p.hostname : p.username;
  }

  @override
  Widget build(BuildContext context) {
    final favoritos = gFFI.favoritePeersModel.peers;
    // Asiste 1.6.4: equipos con Asiste que respondieron ahora en la red local.
    final cercanos = gFFI.lanPeersModel.peers.where((p) => p.lanOnline).toList();
    final vistos = <String>{};
    final lista = <AsisteEquipo>[];
    for (final p in [...favoritos, ...gFFI.recentPeersModel.peers, ...cercanos]) {
      if (!vistos.add(p.id)) continue;
      final enRed = cercanos.any((c) => c.id == p.id);
      lista.add(AsisteEquipo(
          id: p.id,
          nombre: _nombre(p),
          enLinea: p.online || enRed,
          favorito: favoritos.any((f) => f.id == p.id),
          enRed: enRed));
    }
    return AsisteListaEquipos(
      equipos: lista,
      alConectar: (id) => connect(context, id),
      alArchivos: (id) => connect(context, id, isFileTransfer: true),
      alNombre: _asignarNombre,
    );
  }

  Future<void> _asignarNombre(AsisteEquipo e) async {
    final texto = TextEditingController(
        text: e.nombre.contains('@') || e.nombre == 'Equipo' ? '' : e.nombre);
    final nombre = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Asignar nombre'),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Equipo ${asisteAgruparCodigo(e.id)}',
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
            const SizedBox(height: 10),
            TextField(
              controller: texto,
              autofocus: true,
              maxLength: 60,
              decoration: const InputDecoration(
                  hintText: 'Ej.: Ferretería El Progreso - Caja 2',
                  border: OutlineInputBorder()),
              onSubmitted: (v) => Navigator.pop(c, v),
            ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          ElevatedButton(
              onPressed: () => Navigator.pop(c, texto.text),
              child: const Text('Guardar')),
        ],
      ),
    );
    texto.dispose();
    if (nombre == null) return;
    final n = nombre.trim();
    await bind.mainSetPeerAlias(id: e.id, alias: n);
    bind.mainLoadRecentPeers();
    bind.mainLoadFavPeers();
    final error = await asisteAsignarNombre(e.id, n);
    showToast(error == null
        ? (n.isEmpty
            ? 'Nombre quitado.'
            : 'Nombre asignado. El equipo lo mostrará en unos minutos.')
        : 'Guardado solo en esta lista: $error');
  }
}

/// Permite que el agente de soporte (IA) maneje las sesiones de este técnico.
class _InterruptorAgente extends StatefulWidget {
  const _InterruptorAgente({Key? key}) : super(key: key);

  @override
  State<_InterruptorAgente> createState() => _InterruptorAgenteState();
}

class _InterruptorAgenteState extends State<_InterruptorAgente> {
  @override
  void initState() {
    super.initState();
    // Es const: la portada no lo redibuja. Al terminar el arranque, mostrar si quedó activo.
    AsisteControlIA.iniciar().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final habilitado = AsisteControlIA.habilitado;
    // «activo» solo si el servidor de control escucha de verdad.
    final activo = habilitado && AsisteControlIA.activo;
    final sinArrancar = habilitado && !AsisteControlIA.activo;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Tooltip(
        message: sinArrancar ? AsisteControlIA.ultimoError : '',
        child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          if (sinArrancar) {
            await AsisteControlIA.iniciar(forzar: true);
          } else {
            await AsisteControlIA.cambiar(!habilitado);
          }
          if (mounted) setState(() {});
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(activo ? Icons.smart_toy : Icons.smart_toy_outlined,
                size: 15,
                color: activo ? kAsisteVerde : const Color(0xFF94A3B8)),
            const SizedBox(width: 6),
            Text(
                activo
                    ? 'Agente de soporte IA: activo'
                    : sinArrancar
                        ? 'Agente de soporte IA: no arrancó (toque para reintentar)'
                        : 'Agente de soporte IA: apagado (toque para activar)',
                style: TextStyle(
                    fontSize: 11.5,
                    color: activo
                        ? const Color(0xFF2F7D20)
                        : const Color(0xFF64748B))),
          ]),
        ),
      ),
      ),
    );
  }
}
