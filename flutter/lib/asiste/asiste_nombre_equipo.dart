// SacfinPro Asiste 1.6: nombre de este equipo (por ejemplo, el del cliente) en lugar del nombre de Windows.
// Se guarda en la opción «preset-device-name»; el motor la envía al técnico (src/asiste_monitor.rs, device_name)
// y al servidor de Asiste.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/platform_model.dart';
import 'asiste_ajustes_vista.dart';

const String kAsisteNombreEquipo = 'preset-device-name';

class AsisteNombreEquipo extends StatefulWidget {
  const AsisteNombreEquipo({Key? key}) : super(key: key);

  @override
  State<AsisteNombreEquipo> createState() => _AsisteNombreEquipoState();
}

class _AsisteNombreEquipoState extends State<AsisteNombreEquipo> {
  final _texto = TextEditingController();
  String _guardado = '';
  String _windows = '';

  @override
  void initState() {
    super.initState();
    _leer();
  }

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _leer() async {
    final v = await bind.mainGetOption(key: kAsisteNombreEquipo);
    var w = '';
    try {
      w = (jsonDecode(bind.mainGetLoginDeviceInfo())['name'] ?? '').toString();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _guardado = v.trim();
      _windows = w;
      _texto.text = _guardado;
    });
  }

  Future<void> _guardar(String nombre) async {
    final n = nombre.trim();
    await bind.mainSetOption(key: kAsisteNombreEquipo, value: n);
    if (!mounted) return;
    setState(() {
      _guardado = n;
      _texto.text = n;
    });
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
        content: Text(n.isEmpty
            ? 'Se usará el nombre de Windows.'
            : 'Listo: el técnico verá «$n» en la próxima conexión.')));
  }

  @override
  Widget build(BuildContext context) {
    return AsisteTarjetaAjustes(
      titulo: 'Nombre de este equipo',
      hijos: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 0, 8),
          child: Text(
              'Así lo verá el técnico de SacfinPro en lugar del nombre de Windows'
              '${_windows.isEmpty ? '' : ' ($_windows)'}. Por ejemplo: «Ferretería El Progreso - Caja 2». '
              'Soporte SacfinPro también puede ponerlo desde su panel.',
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _texto,
                maxLength: 60,
                onSubmitted: _guardar,
                decoration: InputDecoration(
                  isDense: true,
                  counterText: '',
                  hintText: 'Nombre del cliente o del equipo',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
                onPressed: () => _guardar(_texto.text),
                child: const Text('Guardar')),
            if (_guardado.isNotEmpty) ...[
              const SizedBox(width: 4),
              TextButton(
                  onPressed: () => _guardar(''),
                  child: const Text('Quitar')),
            ],
          ]),
        ),
      ],
    );
  }
}
