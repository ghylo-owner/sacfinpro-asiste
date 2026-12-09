// SacfinPro Asiste 1.4: acceso sin atención (servidores y cajas donde no hay nadie para aceptar la conexión).
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.
//
// Tres condiciones: Asiste instalado como servicio, una clave permanente y que la aprobación no sea solo por clic.
// Cada conexión sigue quedando en el historial de soporte y en la pantalla aparece la ventana de Asiste mientras
// alguien está conectado.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../desktop/pages/desktop_home_page.dart' show setPasswordDialog;
import '../models/platform_model.dart';
import '../models/server_model.dart';
import '../utils/multi_window_manager.dart';
import 'asiste_ajustes_vista.dart';

// Las mismas opciones que lee el motor (src/asiste_monitor.rs). Solo se cambian aquí, en el equipo del cliente.
const String _kAcceso = 'asiste-acceso-soporte';
const String _kEstado = 'asiste-acceso-estado';

class AsisteSinAtencion extends StatefulWidget {
  final ServerModel modelo;
  const AsisteSinAtencion({Key? key, required this.modelo}) : super(key: key);

  @override
  State<AsisteSinAtencion> createState() => _AsisteSinAtencionState();
}

class _AsisteSinAtencionState extends State<AsisteSinAtencion> {
  bool _claveLista = false;
  bool _conSoporte = false;

  @override
  void initState() {
    super.initState();
    _leerClave();
  }

  Future<void> _leerClave() async {
    final v = await bind.mainGetCommon(key: 'permanent-password-set');
    final s = await bind.mainGetOption(key: _kAcceso);
    if (mounted) {
      setState(() {
        _claveLista = v == 'true';
        _conSoporte = s == 'Y';
      });
    }
  }

  /// Con permiso del cliente, el equipo crea una clave al azar y la entrega a soporte; al apagarlo, la borra.
  Future<void> _darASoporte(bool si) async {
    final m = widget.modelo;
    if (si) {
      final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
                title: const Text('Dar la clave a soporte SacfinPro'),
                content: const SizedBox(
                    width: 440,
                    child: Text(
                        'Soporte SacfinPro podrá conectarse a este equipo cuando lo necesite, aunque no haya nadie '
                        'para aceptar.\n\nAsiste crea una clave al azar, que reemplaza a la clave permanente actual, y la '
                        'entrega cifrada a soporte. Cada conexión queda en el historial y se ve en la pantalla. Puede '
                        'quitar este permiso aquí en cualquier momento.')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
                  ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Autorizar')),
                ],
              ));
      if (ok != true) return;
      if (m.verificationMethod == kUseTemporaryPassword) {
        await m.setVerificationMethod(kUseBothPasswords);
      }
      if (m.approveMode == 'click') await m.setApproveMode('');
    }
    await bind.mainSetOption(key: _kAcceso, value: si ? 'Y' : '');
    if (mounted) setState(() => _conSoporte = si);
    // El motor entrega o borra la clave en unos segundos.
    Future.delayed(const Duration(seconds: 25), _leerClave);
  }

  Widget _paso(bool hecho, String texto, String? boton, VoidCallback? alPulsar) {
    final color = hecho ? const Color(0xFF3F9A2C) : const Color(0xFF94A3B8);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 0, 4),
      child: Row(children: [
        Icon(hecho ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(texto, style: const TextStyle(fontSize: 13))),
        if (boton != null)
          OutlinedButton(
              onPressed: alPulsar,
              child: Text(boton, style: const TextStyle(fontSize: 12.5))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.modelo;
    final instalado = bind.mainIsInstalled();
    final conClave = _claveLista && m.verificationMethod != kUseTemporaryPassword;
    final sinSoloClic = m.approveMode != 'click';
    final listo = instalado && conClave && sinSoloClic;
    return AsisteTarjetaAjustes(
      titulo: 'Acceso sin atención',
      sufijo: [
        Text(listo ? 'Activo' : 'Apagado',
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: listo ? const Color(0xFF2F7D20) : const Color(0xFF64748B))),
      ],
      hijos: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 0, 6),
          child: Text(
              'Para servidores y cajas donde no hay nadie que acepte la conexión. Cada conexión queda en el '
              'historial de soporte y en la pantalla aparece la ventana de Asiste mientras alguien está conectado.',
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
        ),
        _paso(
            instalado,
            instalado
                ? 'Instalado como servicio (arranca con Windows)'
                : 'Instalar Asiste como servicio en este equipo',
            instalado ? null : 'Instalar',
            instalado
                ? null
                : () async {
                    await rustDeskWinManager.closeAllSubWindows();
                    bind.mainGotoInstall();
                  }),
        _paso(
            conClave,
            conClave
                ? 'Clave permanente puesta (désela solo a soporte SacfinPro)'
                : 'Poner una clave permanente',
            conClave ? 'Cambiar' : 'Poner clave',
            () => setPasswordDialog(notEmptyCallback: () async {
                  // La clave la eligió el cliente: la que tenía soporte ya no vale y se le avisa que la olvide.
                  if (_conSoporte) {
                    await bind.mainSetOption(key: _kEstado, value: 'R');
                    await bind.mainSetOption(key: _kAcceso, value: '');
                  }
                  if (m.verificationMethod == kUseTemporaryPassword) {
                    await m.setVerificationMethod(kUseBothPasswords);
                  }
                  await _leerClave();
                })),
        _paso(
            sinSoloClic,
            sinSoloClic
                ? 'Acepta la conexión con clave, sin clic en la pantalla'
                : 'Hoy solo se acepta con un clic en la pantalla',
            sinSoloClic ? null : 'Permitir con clave',
            sinSoloClic
                ? null
                : () async {
                    await m.setApproveMode('');
                    if (mounted) setState(() {});
                  }),
        if (instalado)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 0, 4),
            child: Row(children: [
              const Expanded(
                  child: Text('Dar la clave a soporte SacfinPro (la crea este equipo y puede quitarla cuando quiera)',
                      style: TextStyle(fontSize: 13))),
              Switch(value: _conSoporte, onChanged: _darASoporte),
            ]),
          ),
        if (listo)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 0, 0),
            child: TextButton(
                onPressed: () async {
                  if (_conSoporte) await _darASoporte(false);
                  await m.setVerificationMethod(kUseTemporaryPassword);
                  if (mounted) setState(() {});
                  Get.snackbar('Acceso sin atención', 'Apagado: vuelve a pedirse la clave de cada sesión.');
                },
                child: const Text('Apagar el acceso sin atención',
                    style: TextStyle(color: Color(0xFFDC3545), fontSize: 12.5))),
          ),
      ],
    );
  }
}
