// SacfinPro Asiste 1.2: portada del cliente (alternativa C del mockup) y logo animado.
// Esta parte no toca el motor: solo dibuja. La conexión con los datos está en asiste_portada.dart.
// Código propio sobre RustDesk 1.5.4, misma licencia AGPL-3.0.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

const Color _azul = Color(0xFF005FA4);
const Color _azulOscuro = Color(0xFF004A80);
const Color _verde = Color(0xFF3F9A2C);
const Color _verdeLogo = Color(0xFF6CB359);
const Color _gris = Color(0xFF64748B);

/// Pastillas que vuelan hacia el logo, repartidas en círculo: (texto, azul?).
const List<(String, bool)> _pastillas = [
  ('Pantalla', true),
  ('Archivos', false),
  ('Chat', true),
  ('Seguridad', false),
  ('Historial', true),
  ('Técnico', false),
  ('Diagnóstico', true),
  ('Tickets', false),
];

double _tramo(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0).toDouble();

/// El logo de la web y del login: llegan las pastillas, entran las dos mitades,
/// aparece la «S», pasa el brillo y queda el logo con anillos y puntos en órbita.
/// Ciclo de 12 s. Con [animar] en falso muestra el logo quieto (por ejemplo,
/// mientras un técnico ve la pantalla, para no gastar ancho de banda).
class AsisteLogoAnimado extends StatefulWidget {
  final double tamano;
  final bool animar;
  final Duration inicio;

  final double radio;
  final double ancho;
  final double alto;

  const AsisteLogoAnimado(
      {Key? key,
      this.tamano = 130,
      this.radio = 215,
      this.ancho = 380,
      this.alto = 340,
      this.animar = true,
      this.inicio = Duration.zero})
      : super(key: key);

  @override
  State<AsisteLogoAnimado> createState() => _AsisteLogoAnimadoState();
}

class _AsisteLogoAnimadoState extends State<AsisteLogoAnimado>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;

  @override
  void initState() {
    super.initState();
    _ctl =
        AnimationController(vsync: this, duration: const Duration(seconds: 12));
    if (widget.animar) _ctl.repeat();
  }

  @override
  void didUpdateWidget(covariant AsisteLogoAnimado old) {
    super.didUpdateWidget(old);
    if (widget.animar && !_ctl.isAnimating) _ctl.repeat();
    if (!widget.animar && _ctl.isAnimating) _ctl.stop();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  // Segundos transcurridos (el controlador da la fase; los anillos y la órbita
  // necesitan un reloj continuo dentro del ciclo).
  double get _seg =>
      widget.inicio.inMilliseconds / 1000.0 +
      (_ctl.lastElapsedDuration?.inMilliseconds ?? 0) / 1000.0;

  @override
  Widget build(BuildContext context) {
    final l = widget.tamano;
    final ancho = widget.ancho;
    final alto = widget.alto;
    return SizedBox(
      width: ancho,
      height: alto,
      child: AnimatedBuilder(
        animation: _ctl,
        builder: (context, _) {
          if (!widget.animar) {
            return Center(child: _real(l, 1));
          }
          final e = _seg;
          final t = (e % 12) / 12;
          final realOp =
              t < .04 ? 1 - t / .04 : (t < .53 ? 0.0 : _tramo(t, .53, .60));
          final buildOp = t < .54 ? 1.0 : 1 - _tramo(t, .54, .60);
          final hijos = <Widget>[];
          for (var i = 0; i < _pastillas.length; i++) {
            final w = _pastilla(e, i, ancho, alto);
            if (w != null) hijos.add(w);
          }
          hijos.add(Positioned.fill(
            child: CustomPaint(
                painter:
                    _PintorLogo(t: t, e: e, l: l, opConstruccion: buildOp)),
          ));
          if (buildOp > 0) {
            final s = _tramo(t, .39, .53);
            hijos.add(Center(
              child: Opacity(
                opacity: s * buildOp,
                child: Padding(
                  padding: EdgeInsets.only(top: l * .02),
                  child: Text('S',
                      style: TextStyle(
                          fontFamily: 'Georgia',
                          fontWeight: FontWeight.w700,
                          fontSize: l * .76,
                          height: 1,
                          color: Colors.white)),
                ),
              ),
            ));
          }
          if (realOp > 0) hijos.add(Center(child: _real(l, realOp.toDouble())));
          hijos.add(Positioned.fill(
              child: CustomPaint(painter: _PintorBrillo(t: t, l: l))));
          final p = _pildoraAsiste(t, l, ancho, alto);
          if (p != null) hijos.add(p);
          return Stack(clipBehavior: Clip.none, children: hijos);
        },
      ),
    );
  }

  Widget _real(double l, double op) => Opacity(
        opacity: op,
        child: Container(
          width: l,
          height: l,
          decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
            BoxShadow(
                color: _azul.withOpacity(.28),
                blurRadius: 24,
                offset: const Offset(0, 10))
          ]),
          child: Image.asset('assets/isotipo.png', width: l, height: l),
        ),
      );

  Widget? _pastilla(double e, int i, double ancho, double alto) {
    final (texto, azul) = _pastillas[i];
    final ang = i * 2 * math.pi / _pastillas.length;
    final x = math.sin(ang) * widget.radio;
    final y = -math.cos(ang) * widget.radio;
    final d = .05 * (i % 5);
    if (e < d) return null;
    final tc = ((e - d) % 12) / 12;
    double f, op, esc = 1;
    if (tc < .13) {
      f = 1 - .38 * Curves.easeInOut.transform(tc / .13);
      op = math.min(1, tc / .03);
    } else if (tc < .27) {
      f = .62;
      op = 1;
    } else if (tc < .33) {
      final q = (tc - .27) / .06;
      f = .62 * (1 - q);
      esc = 1 - .8 * q;
      op = 1 - q;
    } else {
      return null;
    }
    return Positioned(
      left: ancho / 2 + x * f - 60,
      top: alto / 2 + y * f - 12,
      width: 120,
      height: 24,
      child: Center(
        child: Opacity(
          opacity: op.clamp(0.0, 1.0).toDouble(),
          child: Transform.scale(
            scale: esc,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
              decoration: BoxDecoration(
                color: azul ? _azul : _verdeLogo,
                borderRadius: BorderRadius.circular(99),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x40102040),
                      blurRadius: 10,
                      offset: Offset(0, 4))
                ],
              ),
              child: Text(texto,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _pildoraAsiste(double t, double l, double ancho, double alto) {
    if (t < .72) return null;
    final q = Curves.easeOutBack.transform(_tramo(t, .72, .80));
    final op = t < .96 ? _tramo(t, .72, .77) : 1 - _tramo(t, .96, 1);
    final dx = 30 * (1 - q), dy = -45 * (1 - q);
    return Positioned(
      left: ancho / 2 + l * .30 + dx,
      top: alto / 2 + l * .28 + dy,
      child: Opacity(
        opacity: op,
        child: Transform.scale(
          scale: .4 + .6 * q,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_verde, _azul]),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x66005FA4),
                    blurRadius: 12,
                    offset: Offset(0, 4))
              ],
            ),
            child: const Text('Asiste',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800)),
          ),
        ),
      ),
    );
  }
}

class _PintorLogo extends CustomPainter {
  final double t, e, l, opConstruccion;
  _PintorLogo(
      {required this.t,
      required this.e,
      required this.l,
      required this.opConstruccion});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = l / 2;
    // Anillos que laten (desde los 2,9 s, cada 3,6 s)
    for (final (retardo, color) in [
      (2.9, const Color(0xFF7FA8EC)),
      (4.1, const Color(0xFF7FA8EC)),
      (5.3, const Color(0xFF8FD07A)),
    ]) {
      if (e < retardo) continue;
      final p = ((e - retardo) % 3.6) / 3.6;
      canvas.drawCircle(
          c,
          r * (1 + .6 * p),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = color.withOpacity(.7 * (1 - p)));
    }
    // Puntos en órbita
    if (e > 2.9) {
      final op = _tramo(e, 2.9, 3.5);
      final ang = (e - 2.9) / 20 * 2 * math.pi;
      const colores = [_azul, _verdeLogo, Color(0xFF7FA8EC), Color(0xFF8FD07A)];
      for (var i = 0; i < 4; i++) {
        final a = ang + i * math.pi / 2 - math.pi / 2;
        canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * (r * 1.3),
            l * .025, Paint()..color = colores[i].withOpacity(op));
      }
    }
    // Las dos mitades que llegan desde los lados
    if (opConstruccion > 0) {
      final p = Curves.easeOutCubic.transform(_tramo(t, .29, .40));
      final op = _tramo(t, .29, .35) * opConstruccion;
      if (op > 0) {
        for (final (azul, lado) in [(true, -1.0), (false, 1.0)]) {
          canvas.save();
          canvas.translate(c.dx + lado * l * .35 * (1 - p), c.dy);
          canvas.rotate(-35 * math.pi / 180 * (1 - p));
          canvas.scale(.6 + .4 * p);
          final rect = Rect.fromCircle(center: Offset.zero, radius: r);
          final camino = Path()
            ..addArc(rect, azul ? 3 * math.pi / 4 : -math.pi / 4, math.pi)
            ..close();
          canvas.drawPath(camino,
              Paint()..color = (azul ? _azul : _verdeLogo).withOpacity(op));
          canvas.restore();
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PintorLogo o) => true;
}

class _PintorBrillo extends CustomPainter {
  final double t, l;
  _PintorBrillo({required this.t, required this.l});

  @override
  void paint(Canvas canvas, Size size) {
    if (t < .61 || t > .72) return;
    final p = _tramo(t, .61, .71);
    final c = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: c, radius: l / 2);
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    final x = rect.left + rect.width * (1.5 - 2.1 * p);
    final banda = Rect.fromLTWH(x - l * .4, rect.top, l * .8, rect.height);
    canvas.drawRect(
        banda,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00FFFFFF), Color(0xA6FFFFFF), Color(0x00FFFFFF)],
          ).createShader(banda));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PintorBrillo o) => true;
}

/// Botón pequeño con borde (Copiar, WhatsApp, Clave nueva).
class AsisteBotonChico extends StatelessWidget {
  final IconData icono;
  final String texto;
  final VoidCallback? alPulsar;
  final bool verde;

  const AsisteBotonChico(
      {Key? key,
      required this.icono,
      required this.texto,
      this.alPulsar,
      this.verde = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final color = verde ? const Color(0xFF1F7A3A) : _azul;
    return Material(
      color: verde ? const Color(0xFFEFFAF1) : const Color(0xFFF1F7FD),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: alPulsar,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color:
                    verde ? const Color(0xFFCDEBD3) : const Color(0xFFCFE0F2)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icono, size: 15, color: color),
            const SizedBox(width: 5),
            Text(texto,
                style: TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w600, color: color)),
          ]),
        ),
      ),
    );
  }
}

/// Agrupa el ID de tres en tres: 153872668 → 153 872 668.
String asisteAgruparCodigo(String id) {
  final limpio = id.replaceAll(' ', '');
  if (limpio.isEmpty || int.tryParse(limpio) == null) return id;
  final b = StringBuffer();
  for (var i = 0; i < limpio.length; i++) {
    if (i > 0 && (limpio.length - i) % 3 == 0) b.write(' ');
    b.write(limpio[i]);
  }
  return b.toString();
}

/// La portada del cliente (alternativa C): logo animado, código, clave,
/// botones y «Pedir ayuda». El técnico entra por el enlace de abajo.
class AsistePortadaVista extends StatelessWidget {
  final String codigo;
  final String clave;
  final bool claveDeUnUso;
  final Widget estado;
  final bool animar;
  final Duration inicioAnimacion;
  final String version;
  final VoidCallback? alCopiar;
  final VoidCallback? alWhatsApp;
  final VoidCallback? alNuevaClave;
  final VoidCallback? alPedirAyuda;
  final VoidCallback? alSoyTecnico;
  final VoidCallback? alCodigoFuente;
  final Widget? panelInferior;
  final bool modoTecnico;
  final Widget? tarjetaTecnico;

  const AsistePortadaVista({
    Key? key,
    required this.codigo,
    required this.clave,
    required this.claveDeUnUso,
    required this.estado,
    required this.version,
    this.animar = true,
    this.inicioAnimacion = Duration.zero,
    this.alCopiar,
    this.alWhatsApp,
    this.alNuevaClave,
    this.alPedirAyuda,
    this.alSoyTecnico,
    this.alCodigoFuente,
    this.panelInferior,
    this.modoTecnico = false,
    this.tarjetaTecnico,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -1.2),
          radius: 1.3,
          colors: [Color(0xFFDCECFB), Color(0xFFF6F9FD)],
        ),
      ),
      child: LayoutBuilder(builder: (context, caja) {
        // Con espacio suficiente, abajo van el historial y los equipos.
        final conPanel = panelInferior != null && caja.maxHeight >= 520;
        return Column(
          children: [
            if (conPanel) ...[
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Center(child: _superior(true)),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: panelInferior!,
                ),
              ),
            ] else
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c2) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: c2.maxHeight),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: _superior(false),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            _pie(),
          ],
        );
      }),
    );
  }

  Widget _superior(bool compacto) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(mainAxisSize: MainAxisSize.min, children: [
          ClipRect(
              child: AsisteLogoAnimado(
                  animar: animar,
                  inicio: inicioAnimacion,
                  tamano: compacto ? 108 : 130,
                  radio: compacto ? 190 : 215,
                  alto: compacto ? 262 : 340)),
          const SizedBox(height: 2),
          const Text('Soporte remoto SacfinPro',
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: _azulOscuro)),
          const SizedBox(height: 2),
          Text(
              modoTecnico
                  ? 'Panel del técnico: escriba el código\ndel equipo que va a atender'
                  : 'Dele estos dos datos al técnico\nque le atiende',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
        ]),
        const SizedBox(width: 18),
        if (modoTecnico && tarjetaTecnico != null)
          SizedBox(width: 370, child: tarjetaTecnico)
        else
          Column(mainAxisSize: MainAxisSize.min, children: [
            _tarjeta(compacto),
            SizedBox(height: compacto ? 10 : 12),
            SizedBox(
              width: 370,
              height: compacto ? 40 : 44,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _verde,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.headset_mic, size: 19),
                label: const Text('Pedir ayuda a SacfinPro',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                onPressed: alPedirAyuda,
              ),
            ),
            const SizedBox(height: 8),
            const SizedBox(
              width: 370,
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.lock, size: 14, color: Color(0xFFC08A00)),
                SizedBox(width: 5),
                Flexible(
                  child: Text(
                      'Nadie entra sin estos datos o sin que usted lo apruebe.',
                      style: TextStyle(fontSize: 12, color: _gris)),
                ),
              ]),
            ),
          ]),
      ],
    );
  }

  Widget _pie() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: const BoxDecoration(
        color: Color(0xB3FFFFFF),
        border: Border(top: BorderSide(color: Color(0xFFE3E8EF))),
      ),
      child: Row(children: [
        InkWell(
          onTap: alCodigoFuente,
          child: Text('Asiste $version · Código fuente (AGPL)',
              style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
        ),
        const Spacer(),
        InkWell(
          onTap: alSoyTecnico,
          child: Text(
              modoTecnico
                  ? '‹ Volver a la pantalla del cliente'
                  : 'Soy técnico: conectar a otro equipo ›',
              style: const TextStyle(
                  fontSize: 11.5, color: _azul, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  Widget _tarjeta(bool compacto) {
    return Container(
      width: 370,
      padding: compacto
          ? const EdgeInsets.fromLTRB(20, 10, 20, 12)
          : const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
              color: Color(0x26003C78), blurRadius: 30, offset: Offset(0, 10))
        ],
      ),
      child: Column(children: [
        estado,
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Column(children: [
              const Text('SU CÓDIGO',
                  style:
                      TextStyle(fontSize: 12, color: _gris, letterSpacing: .5)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: SelectableText(asisteAgruparCodigo(codigo),
                    style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        color: _azul,
                        letterSpacing: 1,
                        height: 1.15)),
              ),
              const SizedBox(height: 8),
              const Text('CLAVE',
                  style:
                      TextStyle(fontSize: 12, color: _gris, letterSpacing: .5)),
              SelectableText(claveDeUnUso ? clave : '••••••',
                  style: const TextStyle(
                      fontFamily: 'Consolas',
                      fontSize: 27,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 4,
                      color: Color(0xFF0F1C2E))),
            ]),
          ),
          const SizedBox(width: 10),
          AsisteQrAcceso(codigo: codigo, clave: claveDeUnUso ? clave : ''),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
          AsisteBotonChico(
              icono: Icons.copy, texto: 'Copiar', alPulsar: alCopiar),
          AsisteBotonChico(
              icono: Icons.chat,
              texto: 'WhatsApp',
              alPulsar: alWhatsApp,
              verde: true),
          if (claveDeUnUso)
            AsisteBotonChico(
                icono: Icons.refresh,
                texto: 'Clave nueva',
                alPulsar: alNuevaClave),
        ]),
      ]),
    );
  }
}

/// Una sesión de soporte recibida por este equipo (viene del servidor de Asiste).
class AsisteSesion {
  final DateTime inicio;
  final int? duracionSeg;
  final String tecnico;
  final String tipo;
  final String resultado;

  const AsisteSesion(
      {required this.inicio,
      this.duracionSeg,
      required this.tecnico,
      required this.tipo,
      required this.resultado});

  factory AsisteSesion.desdeJson(Map<String, dynamic> j) => AsisteSesion(
        inicio:
            DateTime.tryParse('${j['inicio']}')?.toLocal() ?? DateTime.now(),
        duracionSeg: j['duracion_s'] is int ? j['duracion_s'] as int : null,
        tecnico: '${j['tecnico_nombre'] ?? ''}'.isNotEmpty
            ? '${j['tecnico_nombre']}'
            : ('${j['tecnico_id'] ?? ''}'.isNotEmpty
                ? 'Técnico ${j['tecnico_id']}'
                : 'Sin identificar'),
        tipo: '${j['tipo_texto'] ?? ''}',
        resultado: '${j['resultado'] ?? ''}',
      );
}

String _dosDig(int n) => n.toString().padLeft(2, '0');

String asisteDuracion(int? s) {
  if (s == null) return '—';
  if (s < 60) return '$s s';
  final m = s ~/ 60;
  if (m < 60) return '$m min ${s % 60} s';
  return '${m ~/ 60} h ${m % 60} min';
}

/// Panel inferior de la portada: «Historial de soporte» y «Equipos».
class AsistePanelInferior extends StatefulWidget {
  final List<AsisteSesion>? sesiones; // null: cargando
  final String? error;
  final Widget equipos;
  final VoidCallback? alActualizar;
  final int pestanaInicial;

  const AsistePanelInferior(
      {Key? key,
      required this.sesiones,
      required this.equipos,
      this.error,
      this.alActualizar,
      this.pestanaInicial = 0})
      : super(key: key);

  @override
  State<AsistePanelInferior> createState() => _AsistePanelInferiorState();
}

class _AsistePanelInferiorState extends State<AsistePanelInferior> {
  late int _pestana = widget.pestanaInicial;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1A0F2850), blurRadius: 6, offset: Offset(0, 1))
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFEEF2F7)))),
          child: Row(children: [
            _tab(0, Icons.history, 'Historial de soporte'),
            const SizedBox(width: 18),
            _tab(1, Icons.computer, 'Equipos'),
            const Spacer(),
            if (_pestana == 0 && widget.alActualizar != null)
              InkWell(
                onTap: widget.alActualizar,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.refresh, size: 17, color: _gris),
                ),
              ),
          ]),
        ),
        Expanded(child: _pestana == 0 ? _historial() : widget.equipos),
      ]),
    );
  }

  Widget _tab(int i, IconData icono, String texto) {
    final activa = _pestana == i;
    return InkWell(
      onTap: () => setState(() => _pestana = i),
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(
                  color: activa ? _azul : Colors.transparent, width: 2)),
        ),
        child: Row(children: [
          Icon(icono, size: 16, color: activa ? _azul : _gris),
          const SizedBox(width: 6),
          Text(texto,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
                  color: activa ? _azul : _gris)),
        ]),
      ),
    );
  }

  Widget _historial() {
    final l = widget.sesiones;
    if (l == null) {
      return const Center(
          child: Text('Cargando historial…',
              style: TextStyle(fontSize: 12.5, color: _gris)));
    }
    if (l.isEmpty) {
      return Center(
          child: Text(
              widget.error ??
                  'Aquí verá cada vez que un técnico de SacfinPro atienda este equipo.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: _gris)));
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 2),
      itemCount: l.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: Color(0xFFF1F4F8)),
      itemBuilder: (_, i) => _fila(l[i]),
    );
  }

  Widget _fila(AsisteSesion s) {
    final ok = s.resultado == 'Correcta';
    final enCurso = s.resultado == 'En curso' || s.resultado == 'Esperando';
    final color = ok
        ? const Color(0xFF2F7D20)
        : (enCurso ? const Color(0xFF005FA4) : const Color(0xFFB42318));
    final inicial = s.tecnico.isNotEmpty ? s.tecnico[0].toUpperCase() : '?';
    final f = s.inicio;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: const Color(0xFFE8F1FA),
          child: Text(inicial,
              style: const TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w700, color: _azul)),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: Text(s.tecnico,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ),
        Expanded(
          flex: 3,
          child: Text(
              '${_dosDig(f.day)}/${_dosDig(f.month)}/${f.year} ${_dosDig(f.hour)}:${_dosDig(f.minute)}',
              style: const TextStyle(fontSize: 12.5, color: _gris)),
        ),
        Expanded(
          flex: 2,
          child: Text(s.tipo.isEmpty ? '—' : s.tipo,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: _gris)),
        ),
        SizedBox(
          width: 80,
          child: Text(asisteDuracion(s.duracionSeg),
              style: const TextStyle(fontSize: 12.5, color: _gris)),
        ),
        Container(
          width: 96,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
              color: color.withOpacity(.10),
              borderRadius: BorderRadius.circular(20)),
          child: Text(s.resultado,
              style: TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w600, color: color)),
        ),
      ]),
    );
  }
}

/// Tarjeta del técnico (modo técnico de la portada): conectar a otro equipo.
class AsisteTarjetaTecnico extends StatefulWidget {
  final String miCodigo;
  final Widget estado;
  final String ultimoCodigo;
  final void Function(String codigo)? alConectar;
  final void Function(String codigo)? alArchivos;

  const AsisteTarjetaTecnico(
      {Key? key,
      required this.miCodigo,
      required this.estado,
      this.ultimoCodigo = '',
      this.alConectar,
      this.alArchivos})
      : super(key: key);

  @override
  State<AsisteTarjetaTecnico> createState() => _AsisteTarjetaTecnicoState();
}

class _AsisteTarjetaTecnicoState extends State<AsisteTarjetaTecnico> {
  late final TextEditingController _codigo =
      TextEditingController(text: asisteAgruparCodigo(widget.ultimoCodigo));

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  String get _limpio => _codigo.text.replaceAll(' ', '').trim();

  void _conectar() {
    if (_limpio.isNotEmpty) widget.alConectar?.call(_limpio);
  }

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 370,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
                color: Color(0x26003C78), blurRadius: 30, offset: Offset(0, 10))
          ],
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: widget.estado),
          const SizedBox(height: 10),
          const Text('CONECTAR A OTRO EQUIPO',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: _gris, letterSpacing: .5)),
          const SizedBox(height: 8),
          TextField(
            controller: _codigo,
            onSubmitted: (_) => _conectar(),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: _azul,
                letterSpacing: 1.5),
            decoration: InputDecoration(
              hintText: 'Código del cliente',
              hintStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF94A3B8),
                  letterSpacing: 0),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _azul, width: 1.6)),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 42,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _azul,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.desktop_windows, size: 18),
                  label: const Text('Conectar',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  onPressed: _conectar,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 42,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: _azul,
                  side: const BorderSide(color: Color(0xFFCFE0F2)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.folder_open, size: 18),
                label: const Text('Archivos'),
                onPressed: () {
                  if (_limpio.isNotEmpty) widget.alArchivos?.call(_limpio);
                },
              ),
            ),
          ]),
        ]),
      ),
      const SizedBox(height: 10),
      Text('Este equipo: ${asisteAgruparCodigo(widget.miCodigo)}',
          style: const TextStyle(fontSize: 12, color: _gris)),
      const SizedBox(height: 4),
      const Text(
          'Doble clic en un equipo de la lista de abajo para conectarse.',
          style: TextStyle(fontSize: 12, color: _gris)),
    ]);
  }
}

/// Un equipo atendido antes (recientes y favoritos del motor).
class AsisteEquipo {
  final String id;
  final String nombre;
  final bool enLinea;
  final bool favorito;
  final bool enRed; // Asiste 1.6.4: detectado en la red local

  const AsisteEquipo(
      {required this.id,
      required this.nombre,
      this.enLinea = false,
      this.favorito = false,
      this.enRed = false});
}

/// Lista de equipos con el mismo estilo del historial.
class AsisteListaEquipos extends StatelessWidget {
  final List<AsisteEquipo> equipos;
  final void Function(String id)? alConectar;
  final void Function(String id)? alArchivos;
  final void Function(AsisteEquipo e)? alNombre;

  const AsisteListaEquipos(
      {Key? key,
      required this.equipos,
      this.alConectar,
      this.alArchivos,
      this.alNombre})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (equipos.isEmpty) {
      return const Center(
          child: Text(
              'Aquí aparecerán los equipos que atienda desde este programa\n'
              'y los equipos cercanos (misma red) que tengan SacfinPro Asiste.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: _gris)));
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 2),
      itemCount: equipos.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 1, color: Color(0xFFF1F4F8)),
      itemBuilder: (_, i) => _fila(equipos[i]),
    );
  }

  Widget _fila(AsisteEquipo e) {
    return InkWell(
      onDoubleTap: () => alConectar?.call(e.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        child: Row(children: [
          Stack(clipBehavior: Clip.none, children: [
            const CircleAvatar(
              radius: 13,
              backgroundColor: Color(0xFFE8F1FA),
              child: Icon(Icons.computer, size: 15, color: _azul),
            ),
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: e.enLinea ? _verde : const Color(0xFFCBD5E1),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
          ]),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: Row(children: [
              if (e.favorito)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(Icons.star, size: 14, color: Color(0xFFE0A100)),
                ),
              Flexible(
                child: Text(e.nombre.isEmpty ? 'Equipo' : e.nombre,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              if (e.enRed)
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                      color: const Color(0xFFE8F1FA),
                      borderRadius: BorderRadius.circular(20)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.wifi, size: 11, color: _azul),
                    SizedBox(width: 3),
                    Text('Cercano',
                        style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: _azul)),
                  ]),
                ),
            ]),
          ),
          Expanded(
            flex: 3,
            child: Text(asisteAgruparCodigo(e.id),
                style: const TextStyle(fontSize: 12.5, color: _gris)),
          ),
          SizedBox(
            width: 70,
            child: Text(e.enLinea ? 'En línea' : 'Apagado',
                style: TextStyle(
                    fontSize: 12,
                    color: e.enLinea ? const Color(0xFF2F7D20) : _gris)),
          ),
          if (alNombre != null) ...[
            AsisteBotonChico(
                icono: Icons.drive_file_rename_outline,
                texto: 'Asignar nombre',
                alPulsar: () => alNombre!(e)),
            const SizedBox(width: 6),
          ],
          AsisteBotonChico(
              icono: Icons.folder_open,
              texto: 'Archivos',
              alPulsar: () => alArchivos?.call(e.id)),
          const SizedBox(width: 6),
          Material(
            color: _azul,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => alConectar?.call(e.id),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text('Conectar',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Texto del QR de acceso: código y, si es de un uso, la clave.
String asisteTextoQr(String codigo, String clave) =>
    'Código: $codigo${clave.isEmpty ? '' : '\nClave: $clave'}';

/// QR con el código y la clave, para que el técnico los lea con el celular.
/// Un clic lo muestra en grande.
class AsisteQrAcceso extends StatelessWidget {
  final String codigo;
  final String clave;
  final double tamano;
  const AsisteQrAcceso(
      {Key? key, required this.codigo, required this.clave, this.tamano = 104})
      : super(key: key);

  Widget _qr(double lado) => QrImageView(
        data: asisteTextoQr(codigo, clave),
        size: lado,
        padding: EdgeInsets.zero,
        backgroundColor: Colors.white,
        eyeStyle:
            const QrEyeStyle(eyeShape: QrEyeShape.square, color: _azul),
        dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square, color: _azulOscuro),
      );

  void _ampliar(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 22, 26, 14),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Escanee con el celular',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _azulOscuro)),
            const SizedBox(height: 14),
            _qr(260),
            const SizedBox(height: 12),
            Text(
                clave.isEmpty
                    ? 'Contiene su código de soporte.'
                    : 'Contiene su código y su clave.',
                style: const TextStyle(fontSize: 12.5, color: _gris)),
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cerrar')),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (codigo.isEmpty) return SizedBox(width: tamano);
    return Tooltip(
      message: 'Clic para ver el QR en grande',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _ampliar(context),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFB9D8F7), width: 1.5),
            ),
            child: _qr(tamano - 15),
          ),
          const SizedBox(height: 3),
          const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.qr_code_scanner, size: 12, color: _azul),
            SizedBox(width: 3),
            Text('Escanear',
                style: TextStyle(
                    fontSize: 11, color: _azul, fontWeight: FontWeight.w600)),
          ]),
        ]),
      ),
    );
  }
}
