// SacfinPro Asiste 1.7: modo «red restringida» (todo el tráfico por el puerto 443).
// Usa la opción «allow-websocket» del motor; check_ws (ver asiste/aplicar_marca.py) la lleva a
// wss://ia.ghylo.net/ws/…, que el servidor propio entrega a hbbs y hbbr.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../consts.dart';
import '../models/platform_model.dart';
import '../models/state_model.dart';
import 'asiste_ajustes_vista.dart';

/// Tiempo sin conexión antes de ofrecer el modo de red restringida en la portada.
const Duration kAsisteEsperaRed = Duration(seconds: 25);

final RxBool asisteRedRestringida =
    (bind.mainGetOptionSync(key: kOptionAllowWebSocket) == 'Y').obs;

/// El motor vuelve a registrarse solo al cambiar la opción.
Future<void> asisteCambiarRed(bool restringida) async {
  await bind.mainSetOption(
      key: kOptionAllowWebSocket, value: restringida ? 'Y' : '');
  asisteRedRestringida.value = restringida;
}

/// Ajustes: interruptor con su explicación.
class AsisteTarjetaRed extends StatelessWidget {
  const AsisteTarjetaRed({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AsisteTarjetaAjustes(
      titulo: 'Red restringida',
      hijos: [
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(children: [
            const Expanded(
              child: Text(
                  'Actívelo si la red de este equipo solo permite navegar por internet (puerto 443) y Asiste '
                  'queda «Sin conexión». La imagen puede ir más lenta, porque pasa siempre por el servidor de SacfinPro.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
            ),
            const SizedBox(width: 12),
            Obx(() => Switch(
                  value: asisteRedRestringida.value,
                  onChanged: asisteCambiarRed,
                )),
          ]),
        ),
      ],
    );
  }
}

/// Portada: tras un rato sin conexión, ofrece cambiar de modo con un toque.
class AsisteAvisoRed extends StatefulWidget {
  final RxBool detenido;
  const AsisteAvisoRed({Key? key, required this.detenido}) : super(key: key);

  @override
  State<AsisteAvisoRed> createState() => _AsisteAvisoRedState();
}

class _AsisteAvisoRedState extends State<AsisteAvisoRed> {
  Timer? _espera;
  bool _mostrar = false;
  late final List<Worker> _vigias;

  @override
  void initState() {
    super.initState();
    _vigias = [
      ever(stateGlobal.svcStatus, (_) => _revisar()),
      ever(widget.detenido, (_) => _revisar()),
    ];
    _revisar();
  }

  @override
  void dispose() {
    for (final v in _vigias) {
      v.dispose();
    }
    _espera?.cancel();
    super.dispose();
  }

  void _revisar() {
    final sinConexion = stateGlobal.svcStatus.value != SvcStatus.ready &&
        !widget.detenido.value;
    if (!sinConexion) {
      _espera?.cancel();
      _espera = null;
      if (_mostrar && mounted) setState(() => _mostrar = false);
      return;
    }
    _espera ??= Timer(kAsisteEsperaRed, () {
      if (mounted) setState(() => _mostrar = true);
    });
  }

  Future<void> _cambiar() async {
    await asisteCambiarRed(!asisteRedRestringida.value);
    _espera?.cancel();
    _espera = null;
    if (!mounted) return;
    setState(() => _mostrar = false);
    _revisar();
  }

  @override
  Widget build(BuildContext context) {
    if (!_mostrar) return const SizedBox.shrink();
    return Obx(() => TextButton(
          onPressed: _cambiar,
          child: Text(
              asisteRedRestringida.value
                  ? 'Sigue sin conexión: volver al modo normal'
                  : '¿Red de empresa? Probar modo red restringida',
              style: const TextStyle(fontSize: 12)),
        ));
  }
}
