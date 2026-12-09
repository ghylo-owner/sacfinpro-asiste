// SacfinPro Asiste 1.5: estilo de la transferencia de archivos (encabezado, panel de cada equipo y lista vacía).
// Solo dibujo, sin el motor, para poder probarlo con imágenes. En tema oscuro se respetan los colores del tema.

import 'package:flutter/material.dart';

import 'asiste_ajustes_vista.dart'
    show asisteOscuro, kAjustesAzul, kAjustesFondo;

const Color _verde = Color(0xFF3F9A2C);
const Color _texto = Color(0xFF1E293B);
const Color _gris = Color(0xFF64748B);
const Color _borde = Color(0xFFE2E8F0);

Color asisteColorLado(bool local) => local ? kAjustesAzul : _verde;

ThemeData asisteTemaArchivos(ThemeData base) =>
    base.brightness == Brightness.dark
        ? base
        : base.copyWith(
            scaffoldBackgroundColor: kAjustesFondo,
            cardColor: const Color(0xFFF8FAFC),
            dividerColor: _borde);

/// Franja superior: qué es esta ventana, con qué equipo y cómo se usa.
class AsisteCabeceraArchivos extends StatelessWidget {
  final String codigo;
  const AsisteCabeceraArchivos({Key? key, required this.codigo})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final oscuro = asisteOscuro(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
          color: oscuro ? Theme.of(context).cardColor : Colors.white,
          border: Border(
              bottom: BorderSide(color: oscuro ? Colors.white12 : _borde))),
      child: Row(children: [
        const Icon(Icons.drive_file_move_outline,
            color: kAjustesAzul, size: 26),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Transferir archivos con $codigo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: oscuro ? Colors.white : _texto)),
            const Text(
                'Marque los archivos y pulse Enviar o Recibir, o arrástrelos al equipo del cliente.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: _gris)),
          ]),
        ),
      ]),
    );
  }
}

/// Marco de cada lado: azul el equipo del técnico, verde el del cliente, para no confundir el destino.
BoxDecoration asisteMarcoArchivos(BuildContext context, bool local) =>
    BoxDecoration(
        color: asisteOscuro(context) ? null : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: asisteColorLado(local).withOpacity(0.35)));

class AsisteEquipoArchivos extends StatelessWidget {
  final bool local;
  final Widget icono;
  const AsisteEquipoArchivos(
      {Key? key, required this.local, required this.icono})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final color = asisteColorLado(local);
    return Row(children: [
      Container(
          width: 40,
          height: 40,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(10)),
          child: icono),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(local ? 'Mi equipo' : 'Equipo del cliente',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: color)),
          Text(local ? 'Desde aquí se envía' : 'Desde aquí se recibe',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: _gris)),
        ]),
      ),
    ]);
  }
}

class AsisteSinTransferencias extends StatelessWidget {
  const AsisteSinTransferencias({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.swap_horiz_rounded,
                size: 44, color: kAjustesAzul.withOpacity(0.6)),
            const SizedBox(height: 8),
            const Text('Sin transferencias',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('Aquí verá el avance de cada archivo.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: _gris)),
          ]),
        ),
      );
}
