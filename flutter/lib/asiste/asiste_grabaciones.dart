// SacfinPro Asiste 1.7: plazo para conservar las grabaciones de este usuario.
// Apagado mientras no se elija un plazo. Solo borra grabaciones hechas por Asiste
// (incoming_/outgoing_ .webm o .mp4) en la carpeta de grabaciones y sus subcarpetas AAAA-MM\equipo.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models/platform_model.dart';
import 'asiste_grabaciones_limpieza.dart';

const String kAsisteOpcionDiasGrabacion = 'asiste-grabaciones-dias';
const List<int> kAsistePlazosGrabacion = [0, 7, 30, 90, 365];

class AsisteGrabaciones {
  AsisteGrabaciones._();
  static Timer? _reloj;

  static int get dias {
    final d = int.tryParse(
            bind.mainGetLocalOption(key: kAsisteOpcionDiasGrabacion)) ??
        0;
    return kAsistePlazosGrabacion.contains(d) ? d : 0;
  }

  static void iniciar() {
    if (_reloj != null) return;
    _reloj = Timer.periodic(const Duration(hours: 24), (_) => _limpiar());
    _limpiar();
  }

  static Future<void> _limpiar() async {
    final d = dias;
    if (d == 0) return;
    try {
      await asisteLimpiarGrabaciones(
          Directory(bind.mainVideoSaveDirectory(root: false)), d);
    } catch (e) {
      debugPrint('Asiste grabaciones: $e');
    }
  }
}

/// Fila de Ajustes › Grabación. El cambio se aplica en la próxima limpieza (al abrir Asiste).
class AsistePlazoGrabaciones extends StatefulWidget {
  const AsistePlazoGrabaciones({Key? key}) : super(key: key);

  @override
  State<AsistePlazoGrabaciones> createState() => _AsistePlazoGrabacionesState();
}

class _AsistePlazoGrabacionesState extends State<AsistePlazoGrabaciones> {
  int _dias = AsisteGrabaciones.dias;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 6),
      child: Row(children: [
        const Expanded(
            child: Text('Conservar mis grabaciones',
                style: TextStyle(fontSize: 14))),
        DropdownButton<int>(
          value: _dias,
          underline: const SizedBox.shrink(),
          items: [
            for (final d in kAsistePlazosGrabacion)
              DropdownMenuItem(
                  value: d,
                  child: Text(d == 0
                      ? 'Siempre'
                      : d == 365
                          ? '1 año y luego borrar'
                          : '$d días y luego borrar')),
          ],
          onChanged: (d) async {
            if (d == null) return;
            await bind.mainSetLocalOption(
                key: kAsisteOpcionDiasGrabacion, value: d == 0 ? '' : '$d');
            if (mounted) setState(() => _dias = d);
          },
        ),
      ]),
    );
  }
}
