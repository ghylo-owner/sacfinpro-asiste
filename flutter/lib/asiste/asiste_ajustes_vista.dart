// SacfinPro Asiste: estilo de la pantalla de Ajustes (menú lateral, tarjetas y controles).
// Solo dibujo, sin el motor, para poder probarlo con imágenes. En tema oscuro se respeta
// el tema del sistema y solo se usa el color de la marca.

import 'package:flutter/material.dart';

const Color kAjustesAzul = Color(0xFF005FA4);
const Color _verde = Color(0xFF3F9A2C);
const Color _texto = Color(0xFF1E293B);
const Color _gris = Color(0xFF64748B);
const Color _borde = Color(0xFFE2E8F0);
const Color kAjustesFondo = Color(0xFFF4F7FB);

bool asisteOscuro(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// Tema de los controles de Ajustes: casillas, opciones, interruptores y botones en azul de la marca.
ThemeData asisteTemaAjustes(ThemeData base) {
  final oscuro = base.brightness == Brightness.dark;
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(primary: kAjustesAzul),
    checkboxTheme: CheckboxThemeData(
      fillColor: MaterialStateProperty.resolveWith((s) {
        if (s.contains(MaterialState.disabled)) return null;
        return s.contains(MaterialState.selected) ? kAjustesAzul : null;
      }),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    ),
    radioTheme: RadioThemeData(
      fillColor: MaterialStateProperty.resolveWith((s) {
        if (s.contains(MaterialState.disabled)) return null;
        return s.contains(MaterialState.selected) ? kAjustesAzul : _gris;
      }),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    ),
    switchTheme: SwitchThemeData(
      trackColor: MaterialStateProperty.resolveWith(
          (s) => s.contains(MaterialState.selected) ? _verde : null),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kAjustesAzul,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 36),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        textStyle:
            base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kAjustesAzul,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    ),
    dividerColor: oscuro ? base.dividerColor : _borde,
  );
}

/// Encabezado del menú lateral: logo y «Ajustes».
class AsisteCabeceraAjustes extends StatelessWidget {
  final String titulo;
  const AsisteCabeceraAjustes({Key? key, this.titulo = 'Ajustes'})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final oscuro = asisteOscuro(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 12, 14),
      child: Row(children: [
        ClipOval(
          child: Image.asset('assets/isotipo.png',
              width: 34,
              height: 34,
              errorBuilder: (_, __, ___) => Container(
                  width: 34,
                  height: 34,
                  color: kAjustesAzul,
                  alignment: Alignment.center,
                  child: const Text('S',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: oscuro ? Colors.white : _texto)),
              const Text('SacfinPro Asiste',
                  style: TextStyle(fontSize: 11.5, color: _gris)),
            ],
          ),
        ),
      ]),
    );
  }
}

/// Opción del menú lateral.
class AsisteItemAjustes extends StatelessWidget {
  final IconData icono;
  final String texto;
  final bool elegido;
  final VoidCallback? alPulsar;

  const AsisteItemAjustes(
      {Key? key,
      required this.icono,
      required this.texto,
      this.elegido = false,
      this.alPulsar})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final oscuro = asisteOscuro(context);
    final color = elegido
        ? kAjustesAzul
        : (oscuro ? Colors.white70 : const Color(0xFF475569));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Material(
        color: elegido
            ? kAjustesAzul.withOpacity(oscuro ? 0.25 : 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: alPulsar,
          child: SizedBox(
            height: 40,
            child: Row(children: [
              const SizedBox(width: 12),
              Icon(icono, size: 19, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(texto,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14,
                        color: color,
                        fontWeight:
                            elegido ? FontWeight.w700 : FontWeight.w500)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta de un grupo de opciones.
class AsisteTarjetaAjustes extends StatelessWidget {
  final String titulo;
  final List<Widget>? sufijo;
  final List<Widget> hijos;
  final double ancho;

  const AsisteTarjetaAjustes(
      {Key? key,
      required this.titulo,
      required this.hijos,
      this.sufijo,
      this.ancho = 560})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final oscuro = asisteOscuro(context);
    return Row(children: [
      Flexible(
        child: Container(
          width: ancho,
          margin: const EdgeInsets.only(left: 18, top: 14, right: 8),
          decoration: BoxDecoration(
            color: oscuro ? Theme.of(context).cardColor : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: oscuro ? Colors.white12 : _borde),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
                child: Row(children: [
                  Container(
                    width: 4,
                    height: 16,
                    decoration: BoxDecoration(
                        color: kAjustesAzul,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(titulo,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: oscuro ? Colors.white : _texto)),
                  ),
                  ...?sufijo,
                ]),
              ),
              ...hijos.map((e) => Padding(
                  padding: const EdgeInsets.only(top: 2, right: 14), child: e)),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    ]);
  }
}
