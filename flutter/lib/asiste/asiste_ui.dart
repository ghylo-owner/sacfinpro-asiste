// SacfinPro Asiste: piezas de la pantalla del cliente (mockup «Cliente», fase 1).
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../consts.dart';
import '../common.dart';
import '../models/platform_model.dart';
import '../models/state_model.dart';
import '../models/server_model.dart';
import 'asiste_portada.dart';
import 'asiste_red.dart';

// Debe coincidir con la versión de flutter/pubspec.yaml y Cargo.toml (y con la etiqueta asiste-*).
const String kAsisteVersion = '1.7.4';
const String kAsisteFuente = 'https://github.com/ghylo-owner/sacfinpro-asiste';
const String kAsisteAyudaPorDefecto =
    'https://sacfin-dashboard.vercel.app/soporte';

/// Segundos que espera la ventana de aprobación antes de rechazar sola.
const int kAsisteSegundosAprobacion = 60;

const Color kAsisteAzul = Color(0xFF005FA4);
const Color kAsisteVerde = Color(0xFF3F9A2C);

/// Dirección del botón «Pedir ayuda». Se puede cambiar con la opción
/// `asiste-ayuda-url` en SacfinProAsiste2.toml.
String asisteUrlAyuda() {
  final v = bind.mainGetOptionSync(key: 'asiste-ayuda-url').trim();
  return v.startsWith('http') ? v : kAsisteAyudaPorDefecto;
}

/// Estado de la conexión con el servidor, en palabras del cliente.
/// Consulta el estado cada segundo por su cuenta: en RustDesk lo actualizaba la barra
/// inferior de la pantalla del técnico, que la portada del cliente no muestra.
/// Si el servicio está detenido, al tocarlo se inicia.
class AsisteEstado extends StatefulWidget {
  const AsisteEstado({Key? key}) : super(key: key);

  @override
  State<AsisteEstado> createState() => _AsisteEstadoState();
}

class _AsisteEstadoState extends State<AsisteEstado> {
  Timer? _reloj;
  final _detenido = false.obs;

  @override
  void initState() {
    super.initState();
    _consultar();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) => _consultar());
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _consultar() async {
    try {
      final estado =
          jsonDecode(await bind.mainGetConnectStatus()) as Map<String, dynamic>;
      final n = estado['status_num'] as int;
      stateGlobal.svcStatus.value = n == 0
          ? SvcStatus.connecting
          : (n == 1 ? SvcStatus.ready : SvcStatus.notReady);
      _detenido.value = bind.mainGetOptionSync(key: kOptionStopService) == 'Y';
      // Bloquea Ajustes mientras alguien ve la pantalla (lo hacía la barra del técnico).
      final videos = estado['video_conn_count'];
      if (videos is int) stateGlobal.videoConnCount.value = videos;
    } catch (_) {
      stateGlobal.svcStatus.value = SvcStatus.notReady;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final s = stateGlobal.svcStatus.value;
      final detenido = _detenido.value;
      final listo = s == SvcStatus.ready && !detenido;
      final color = listo
          ? kAsisteVerde
          : (s == SvcStatus.connecting && !detenido
              ? kColorWarn
              : Colors.redAccent);
      final texto = detenido
          ? 'Servicio detenido · toque para iniciar'
          : (listo
              ? 'Conectado'
              : (s == SvcStatus.connecting ? 'Conectando…' : 'Sin conexión'));
      final marca = InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: detenido ? () => start_service(true) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(texto,
                  style: TextStyle(
                      fontSize: 12, color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [marca, AsisteAvisoRed(detenido: _detenido)],
      );
    });
  }
}

/// Texto de bienvenida del panel izquierdo.
class AsisteBienvenida extends StatelessWidget {
  const AsisteBienvenida({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 16, top: 12, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AsisteEstado(),
          const SizedBox(height: 10),
          Text('Soporte remoto SacfinPro',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Dé su código y su clave al técnico de SacfinPro. '
            'Nadie puede entrar a este equipo sin ellos o sin que usted lo permita.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Botón grande «Pedir ayuda».
class AsistePedirAyuda extends StatelessWidget {
  const AsistePedirAyuda({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 16, top: 4, bottom: 8),
      child: SizedBox(
        width: double.infinity,
        height: 36,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: kAsisteVerde,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: const Icon(Icons.support_agent, size: 18),
          label: const Text('Pedir ayuda'),
          onPressed: () => launchUrlString(asisteUrlAyuda()),
        ),
      ),
    );
  }
}

/// Pie con la versión y el aviso de licencia (AGPL: enlace al código fuente).
class AsistePie extends StatelessWidget {
  const AsistePie({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final gris = Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      InkWell(
        onTap: () => asisteCambiarModo(false),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Text('‹ Pantalla del cliente',
              style: TextStyle(
                  fontSize: 12,
                  color: kAsisteAzul,
                  fontWeight: FontWeight.w600)),
        ),
      ),
      InkWell(
        onTap: () => launchUrlString(kAsisteFuente),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            'Asiste $kAsisteVersion · basado en RustDesk (AGPL-3.0) · código fuente',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: gris),
          ),
        ),
      ),
    ]);
  }
}

/// Permisos sencillos en la ventana «… quiere conectarse».
/// Usa los mismos permisos de RustDesk: keyboard y file.
class AsistePermisos extends StatefulWidget {
  final Client client;
  final bool canModify;
  final void Function(VoidCallback) alPulsar;

  const AsistePermisos(
      {Key? key,
      required this.client,
      required this.canModify,
      required this.alPulsar})
      : super(key: key);

  @override
  State<AsistePermisos> createState() => _AsistePermisosState();
}

class _AsistePermisosState extends State<AsistePermisos> {
  Client get client => widget.client;

  void _cambiar(String nombre, bool valor) {
    widget.alPulsar(() {
      bind.cmSwitchPermission(connId: client.id, name: nombre, enabled: valor);
      setState(() {
        if (nombre == 'keyboard') client.keyboard = valor;
        if (nombre == 'file') client.file = valor;
      });
    });
  }

  Widget _fila(String texto, bool valor, String? nombre) {
    final editable = widget.canModify && nombre != null;
    return InkWell(
      onTap: editable ? () => _cambiar(nombre, !valor) : null,
      child: Row(
        children: [
          Checkbox(
            value: valor,
            activeColor: kAsisteAzul,
            onChanged: editable ? (v) => _cambiar(nombre, v ?? false) : null,
          ),
          Expanded(child: Text(texto, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(5),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Theme.of(context).colorScheme.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 1,
            offset: const Offset(0, 1.5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8, bottom: 2),
            child: Text('Usted decide qué puede hacer:',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          ),
          _fila('Ver mi pantalla', true, null),
          _fila('Usar mi mouse y teclado', client.keyboard, 'keyboard'),
          _fila('Copiar archivos a este equipo', client.file, 'file'),
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 4, right: 8),
            child: Text(
              'Puede terminar la sesión cuando quiera con el botón «Terminar sesión».',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
