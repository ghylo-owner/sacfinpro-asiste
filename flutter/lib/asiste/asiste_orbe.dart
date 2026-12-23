// SacfinPro Asiste 1.7.1: botón redondo claro con ícono de línea, un color por función
// (mismo estilo que la barra lateral de SacfinPro). Solo dibujo.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'package:flutter/material.dart';

class AsisteColores {
  AsisteColores._();
  static const Color azul = Color(0xFF2563EB);
  static const Color verde = Color(0xFF16A34A);
  static const Color morado = Color(0xFF9333EA);
  static const Color celeste = Color(0xFF0891B2);
  static const Color naranja = Color(0xFFEA7A0C);
  static const Color rojo = Color(0xFFDC2626);
  static const Color rosa = Color(0xFFDB2777);
  static const Color petroleo = Color(0xFF0F766E);
  static const Color apagado = Color(0xFF94A3B8);
}

class AsisteOrbe extends StatelessWidget {
  final IconData icono;
  final Color color;
  final double lado;
  final VoidCallback? alPulsar;

  const AsisteOrbe(
      {Key? key,
      required this.icono,
      required this.color,
      this.lado = 30,
      this.alPulsar})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final dibujo = Ink(
      width: lado,
      height: lado,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(Colors.white, color, .03)!,
            Color.lerp(Colors.white, color, .24)!,
          ],
        ),
        border: Border.all(color: Color.lerp(Colors.white, color, .45)!),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(.20),
              blurRadius: 4,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Icon(icono, size: lado * .56, color: color),
    );
    return Material(
      type: MaterialType.transparency,
      child: alPulsar == null
          ? dibujo
          : InkWell(
              customBorder: const CircleBorder(),
              onTap: alPulsar,
              child: dibujo),
    );
  }
}
