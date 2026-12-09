// SacfinPro Asiste: vista de la sesión (ventana del cliente y barra del técnico).
// Solo dibujo, sin el motor, para poder probarla con imágenes.

import 'package:flutter/material.dart';

const Color _azul = Color(0xFF005FA4);
const Color _verde = Color(0xFF3F9A2C);
const Color _rojo = Color(0xFFDC3545);
const Color _gris = Color(0xFF64748B);
const Color _texto = Color(0xFF1E293B);
const Color _borde = Color(0xFFE2E8F0);

// ───────────────────────── Barra del técnico ─────────────────────────

const Color kAsisteBarraAzul = _azul;
const Color kAsisteBarraRojo = _rojo;
const Color kAsisteBarraGris = Color(0xFF64748B);

/// Ficha del equipo en el panel de Asiste (pide la clave del panel).
const String kAsisteFicha = 'https://ia.ghylo.net/asiste/ficha?id=';

/// Opción local del técnico («allow-»: apagada mientras no la marque).
const String kAsisteOpcionFichaAuto = 'allow-asiste-ficha-auto';

/// Etiqueta corta en español para cada botón de la barra (según su texto de ayuda).
String? asisteEtiquetaBarra(String ayuda) {
  switch (ayuda) {
    case 'Pin Toolbar':
      return 'Fijar';
    case 'Unpin Toolbar':
      return 'Fijada';
    case 'Mobile Actions':
      return 'Móvil';
    case 'Select Monitor':
      return 'Monitor';
    case 'Control Actions':
      return 'Acciones';
    case 'Display Settings':
      return 'Pantalla';
    case 'Keyboard Settings':
      return 'Teclado';
    case 'Chat':
    case 'Text chat':
      return 'Chat';
    case 'Voice call':
      return 'Llamada';
    case 'Waiting':
      return 'Llamando';
    case 'Start session recording':
      return 'Grabar';
    case 'Stop session recording':
      return 'Detener';
    case 'Ficha del equipo':
      return 'Ficha';
    case 'Close':
      return 'Salir';
  }
  return null;
}

/// Dibujo de un botón de la barra: fondo suave con ícono del color de acento;
/// al pasar el mouse (o si está activo) fondo lleno con ícono blanco.
class AsisteBotonBarra extends StatelessWidget {
  final Widget Function(Color color, double lado) icono;
  final String? etiqueta;
  final Color acento;
  final bool resaltado;

  const AsisteBotonBarra(
      {Key? key,
      required this.icono,
      this.etiqueta,
      this.acento = _azul,
      this.resaltado = false})
      : super(key: key);

  static const double ancho = 52;
  static const double alto = 50;
  static const double anchoSinEtiqueta = 34;
  static const double altoSinEtiqueta = 34;

  @override
  Widget build(BuildContext context) {
    final fondo = resaltado ? acento : acento.withOpacity(0.10);
    final frente = resaltado ? Colors.white : acento;
    final caja = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 34,
      height: 30,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(9),
      ),
      alignment: Alignment.center,
      child: icono(frente, 26),
    );
    if (etiqueta == null) return caja;
    return SizedBox(
      width: ancho,
      height: alto,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          caja,
          const SizedBox(height: 3),
          Text(etiqueta!,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                  fontSize: 10.5,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  color: acento == _azul ? const Color(0xFF334155) : acento)),
        ],
      ),
    );
  }
}

/// Marca al inicio de la barra.
class AsisteMarcaBarra extends StatelessWidget {
  final bool vertical;
  const AsisteMarcaBarra({Key? key, this.vertical = false}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final logo = ClipOval(
      child: Image.asset('assets/isotipo.png',
          width: 26,
          height: 26,
          errorBuilder: (_, __, ___) => Container(
              width: 26,
              height: 26,
              color: _azul,
              alignment: Alignment.center,
              child: const Text('S',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)))),
    );
    final separador = Container(
        width: vertical ? 30 : 1,
        height: vertical ? 1 : 30,
        color: _borde,
        margin: vertical
            ? const EdgeInsets.symmetric(vertical: 6)
            : const EdgeInsets.symmetric(horizontal: 6));
    final hijos = <Widget>[
      Padding(padding: const EdgeInsets.all(6), child: logo),
      separador,
    ];
    return vertical
        ? Column(mainAxisSize: MainAxisSize.min, children: hijos)
        : Row(mainAxisSize: MainAxisSize.min, children: hijos);
  }
}

/// Decoración del contenedor de la barra.
BoxDecoration asisteDecoracionBarra() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _borde),
    );

// ───────────────────────── Ventana del cliente ─────────────────────────

/// Encabezado de la ventana del cliente: quién le atiende y el tiempo.
class AsisteCabeceraSesion extends StatelessWidget {
  final String nombre;
  final String codigo;
  final String estado;
  final bool conectado;
  final Widget? tiempo;
  final Widget? cuentaRegresiva;
  final String? detalle;
  final IconData? iconoAccion;
  final String? textoAccion;
  final VoidCallback? alAccion;

  const AsisteCabeceraSesion({
    Key? key,
    required this.nombre,
    required this.codigo,
    required this.estado,
    this.conectado = true,
    this.tiempo,
    this.cuentaRegresiva,
    this.detalle,
    this.iconoAccion,
    this.textoAccion,
    this.alAccion,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final inicial =
        nombre.trim().isEmpty ? '?' : nombre.trim()[0].toUpperCase();
    return Container(
      margin: const EdgeInsets.fromLTRB(4, 8, 4, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF004A80), _azul, Color(0xFF2F8A3A)],
          stops: [0, 0.55, 1],
        ),
        boxShadow: const [
          BoxShadow(
              color: Color(0x22004A80), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white70, width: 2),
              ),
              child: Text(inicial,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800, color: _azul)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(conectado ? 'LE ATIENDE' : 'SOLICITUD DE',
                      style: const TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                          color: Colors.white70)),
                  Text(nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white)),
                  Text('Código $codigo',
                      style:
                          const TextStyle(fontSize: 12, color: Colors.white70)),
                ],
              ),
            ),
            if (iconoAccion != null)
              Tooltip(
                message: textoAccion ?? '',
                child: Material(
                  color: Colors.white.withOpacity(0.18),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: alAccion,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(iconoAccion, size: 20, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ]),
          if (detalle != null && detalle!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(detalle!,
                  style: const TextStyle(fontSize: 12, color: Colors.white)),
            ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                    color: conectado ? _verde : const Color(0xFFE0A100),
                    shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(estado,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: conectado
                          ? const Color(0xFF2F7D20)
                          : const Color(0xFF8A6100))),
              if (tiempo != null) ...[
                const Text('  ·  ',
                    style: TextStyle(fontSize: 12.5, color: _gris)),
                DefaultTextStyle.merge(
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _texto,
                        fontFeatures: [FontFeature.tabularFigures()]),
                    child: tiempo!),
              ],
              if (cuentaRegresiva != null) ...[
                const SizedBox(width: 6),
                DefaultTextStyle.merge(
                    style: const TextStyle(fontSize: 12, color: _gris),
                    child: cuentaRegresiva!),
              ],
            ]),
          ),
        ],
      ),
    );
  }
}

/// Un permiso de la sesión.
class AsistePermiso {
  final IconData icono;
  final String texto;
  final String ayuda;
  final bool activo;
  final ValueChanged<bool>? alCambiar;

  const AsistePermiso(
      {required this.icono,
      required this.texto,
      this.ayuda = '',
      required this.activo,
      this.alCambiar});
}

/// Lista de permisos con nombre y un interruptor por fila.
class AsisteListaPermisos extends StatelessWidget {
  final List<AsistePermiso> permisos;
  final bool puedeCambiar;

  const AsisteListaPermisos(
      {Key? key, required this.permisos, this.puedeCambiar = true})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(4, 2, 4, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Text('Lo que puede hacer el técnico',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w800, color: _texto)),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 6),
              children: [for (final p in permisos) _fila(p)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fila(AsistePermiso p) {
    final color = p.activo ? _azul : const Color(0xFF94A3B8);
    final fila = InkWell(
      onTap: puedeCambiar && p.alCambiar != null
          ? () => p.alCambiar!(!p.activo)
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 3, 10, 3),
        child: Row(children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(p.icono, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(p.texto,
                style: TextStyle(
                    fontSize: 13,
                    color: p.activo ? _texto : _gris,
                    fontWeight: FontWeight.w500)),
          ),
          SizedBox(
              width: 46,
              height: 28,
              child: FittedBox(
                fit: BoxFit.contain,
                child: Switch(
                  value: p.activo,
                  activeColor: Colors.white,
                  activeTrackColor: _verde,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: const Color(0xFFCBD5E1),
                  onChanged: puedeCambiar ? p.alCambiar : null,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              )),
        ]),
      ),
    );
    return p.ayuda.isEmpty ? fila : Tooltip(message: p.ayuda, child: fila);
  }
}

/// Botón ancho de la ventana del cliente (Terminar sesión, Aceptar…).
class AsisteBotonAncho extends StatelessWidget {
  final String texto;
  final Widget? icono;
  final Color color;
  final Color colorTexto;
  final BoxBorder? borde;
  final GestureTapCallback? alPulsar;
  final GestureTapDownCallback? alPresionar;

  const AsisteBotonAncho(
      {Key? key,
      required this.texto,
      this.icono,
      required this.color,
      this.colorTexto = Colors.white,
      this.borde,
      this.alPulsar,
      this.alPresionar})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(11);
    return Container(
      height: 40,
      decoration:
          BoxDecoration(color: color, borderRadius: radio, border: borde),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radio,
          onTap: alPulsar,
          onTapDown: alPresionar,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icono != null) ...[icono!, const SizedBox(width: 6)],
            Flexible(
              child: Text(texto,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: colorTexto,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ),
    );
  }
}
