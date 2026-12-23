// Prueba visual de la sesión de Asiste 1.2.3: barra del técnico y ventana del cliente.
// Uso (Windows, tras aplicar la marca):
//   flutter test --update-goldens test_asiste/sesion_test.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hbb/asiste/asiste_orbe.dart';
import 'package:flutter_hbb/asiste/asiste_sesion_vista.dart';

Future<void> _fuente(String familia, List<String> archivos) async {
  final f = FontLoader(familia);
  for (final a in archivos) {
    if (File(a).existsSync()) {
      final b = File(a).readAsBytesSync();
      f.addFont(Future.value(ByteData.view(b.buffer)));
    }
  }
  await f.load();
}

Widget _boton(String svg, String ayuda,
        {Color acento = kAsisteBarraAzul, bool resaltado = false}) =>
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
      child: AsisteBotonBarra(
        etiqueta: asisteEtiquetaBarra(ayuda),
        acento: acento,
        resaltado: resaltado,
        icono: (c, l) => SvgPicture.asset('assets/$svg',
            colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
            width: l,
            height: l),
      ),
    );

Widget _barra() => Container(
      color: const Color(0xFF1565C0),
      alignment: Alignment.topCenter,
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        elevation: 6,
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: asisteDecoracionBarra(),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const AsisteMarcaBarra(),
            _boton('pinned.svg', 'Unpin Toolbar'),
            _boton('actions.svg', 'Control Actions', resaltado: true),
            _boton('display.svg', 'Display Settings'),
            _boton('keyboard_mouse.svg', 'Keyboard Settings'),
            _boton('chat.svg', 'Chat'),
            _boton('rec.svg', 'Start session recording'),
            _boton('close.svg', 'Close',
                acento: kAsisteBarraRojo, resaltado: true),
          ]),
        ),
      ),
    );

Widget _ventana({bool aprobando = false}) => Container(
      color: const Color(0xFFF6F8FB),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Column(children: [
        AsisteCabeceraSesion(
          nombre: 'Sacfin',
          codigo: '153 872 668',
          conectado: !aprobando,
          estado: aprobando ? 'Quiere conectarse a su equipo' : 'Conectado',
          tiempo: aprobando ? null : const Text('00:04:26'),
          cuentaRegresiva: aprobando ? const Text('48 s') : null,
          iconoAccion: aprobando ? null : Icons.chat_bubble_outline_rounded,
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: AsisteListaPermisos(permisos: [
              AsistePermiso(
                  icono: Icons.mouse_outlined,
                  color: AsisteColores.azul,
                  texto: 'Usar mi teclado y mouse',
                  activo: true,
                  alCambiar: (_) {}),
              AsistePermiso(
                  icono: Icons.content_paste_outlined,
                  color: AsisteColores.verde,
                  texto: 'Copiar y pegar texto',
                  activo: true,
                  alCambiar: (_) {}),
              AsistePermiso(
                  icono: Icons.upload_file_outlined,
                  color: AsisteColores.morado,
                  texto: 'Copiar archivos',
                  activo: true,
                  alCambiar: (_) {}),
              AsistePermiso(
                  icono: Icons.volume_up_outlined,
                  color: AsisteColores.celeste,
                  texto: 'Escuchar mi sonido',
                  activo: false,
                  alCambiar: (_) {}),
              AsistePermiso(
                  icono: Icons.restart_alt_outlined,
                  color: AsisteColores.naranja,
                  texto: 'Reiniciar el equipo',
                  activo: true,
                  alCambiar: (_) {}),
              AsistePermiso(
                  icono: Icons.videocam_outlined,
                  color: AsisteColores.rojo,
                  texto: 'Grabar la sesión',
                  activo: true,
                  alCambiar: (_) {}),
              AsistePermiso(
                  icono: Icons.block_outlined,
                  color: AsisteColores.rosa,
                  texto: 'Bloquear mi teclado y mouse',
                  activo: false,
                  alCambiar: (_) {}),
              AsistePermiso(
                  icono: Icons.visibility_off_outlined,
                  color: AsisteColores.petroleo,
                  texto: 'Ocultar mi pantalla',
                  activo: false,
                  alCambiar: (_) {}),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
          child: AsisteBotonAncho(
            texto: 'Terminar sesión',
            color: kAsisteBarraRojo,
            icono: const Icon(Icons.link_off_rounded,
                color: Colors.white, size: 16),
            alPulsar: () {},
          ),
        ),
      ]),
    );

Widget _app(Widget hijo) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Segoe UI', useMaterial3: false),
      home: Scaffold(body: hijo),
    );

Future<void> _cargar(WidgetTester tester) async {
  await tester.runAsync(() async {
    final ctx = tester.element(find.byType(Scaffold));
    await precacheImage(const AssetImage('assets/isotipo.png'), ctx);
    await Future.delayed(const Duration(milliseconds: 600));
  });
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    const w = r'C:\Windows\Fonts\';
    await _fuente(
        'Segoe UI', ['${w}segoeui.ttf', '${w}segoeuib.ttf', '${w}seguisb.ttf']);
    final iconos = Platform.environment['MATERIAL_ICONS'];
    if (iconos != null) await _fuente('MaterialIcons', [iconos]);
  });

  testWidgets('barra del técnico', (tester) async {
    tester.view.physicalSize = const Size(640, 110);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(_app(_barra()));
    await _cargar(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('capturas/sesion_barra.png'));
  });

  testWidgets('ventana del cliente', (tester) async {
    tester.view.physicalSize = const Size(320, 530);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(_app(_ventana()));
    await _cargar(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('capturas/sesion_ventana.png'));
  });

  testWidgets('ventana pidiendo permiso', (tester) async {
    tester.view.physicalSize = const Size(320, 530);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(_app(_ventana(aprobando: true)));
    await _cargar(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('capturas/sesion_ventana_espera.png'));
  });
}
