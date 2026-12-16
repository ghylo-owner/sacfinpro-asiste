// Prueba visual de la portada de Asiste 1.2 (no corre en CI: está fuera de test/).
// Uso (Windows, tras aplicar la marca):
//   flutter test --update-goldens test_asiste/portada_test.dart
// Deja las imágenes en test_asiste/capturas/ para revisarlas.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hbb/asiste/asiste_portada_vista.dart';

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

Widget _app(bool animar, {bool tecnico = false}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Segoe UI', useMaterial3: false),
      home: Scaffold(
        body: AsistePortadaVista(
          codigo: '153872668',
          clave: 'i9vdsu',
          claveDeUnUso: true,
          version: '1.2.2',
          animar: animar,
          modoTecnico: tecnico,
          tarjetaTecnico: AsisteTarjetaTecnico(
            miCodigo: '153872668',
            estado: const Text('●  Conectado',
                style: TextStyle(fontSize: 12, color: Color(0xFF3F9A2C))),
            alConectar: (_) {},
          ),
          alPedirAyuda: () {},
          alCopiar: () {},
          alWhatsApp: () {},
          alNuevaClave: () {},
          panelInferior: AsistePanelInferior(
            key: ValueKey(tecnico),
            pestanaInicial: tecnico ? 1 : 0,
            alActualizar: () {},
            equipos: AsisteListaEquipos(alNombre: (_) {}, equipos: const [
              AsisteEquipo(
                  id: '109632820',
                  nombre: 'Administrador@win-mktn79o7b79',
                  enLinea: true,
                  favorito: true),
              AsisteEquipo(
                  id: '284551730',
                  nombre: 'Caja 2 - Ferreteria El Progreso',
                  enLinea: true),
              AsisteEquipo(id: '310998211', nombre: 'contabilidad@pc-oficina'),
            ]),
            sesiones: [
              AsisteSesion(
                  inicio: DateTime(2026, 12, 7, 21, 40),
                  duracionSeg: 77,
                  tecnico: 'Ana Torres',
                  tipo: 'Control remoto',
                  resultado: 'Correcta'),
              AsisteSesion(
                  inicio: DateTime(2026, 12, 7, 20, 38),
                  duracionSeg: 63,
                  tecnico: 'Administrador',
                  tipo: 'Control remoto',
                  resultado: 'Correcta'),
              AsisteSesion(
                  inicio: DateTime(2026, 12, 7, 20, 33),
                  duracionSeg: 30,
                  tecnico: 'Sin identificar',
                  tipo: '',
                  resultado: 'No autorizada'),
              AsisteSesion(
                  inicio: DateTime(2026, 12, 6, 16, 5),
                  duracionSeg: 1520,
                  tecnico: 'Carlos Pérez',
                  tipo: 'Archivos',
                  resultado: 'Correcta'),
            ],
          ),
          estado: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
                color: const Color(0x1F3F9A2C),
                borderRadius: BorderRadius.circular(20)),
            child: const Text('●  Conectado',
                style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF3F9A2C),
                    fontWeight: FontWeight.w600)),
          ),
        ),
      ),
    );

void main() {
  setUpAll(() async {
    const w = r'C:\Windows\Fonts\';
    await _fuente(
        'Segoe UI', ['${w}segoeui.ttf', '${w}segoeuib.ttf', '${w}seguisb.ttf']);
    await _fuente('Consolas', ['${w}consola.ttf', '${w}consolab.ttf']);
    await _fuente('Georgia', ['${w}georgiab.ttf']);
    final iconos = Platform.environment['MATERIAL_ICONS'];
    if (iconos != null) await _fuente('MaterialIcons', [iconos]);
  });

  for (final (nombre, ms) in [
    ('a_2500ms', 2500),
    ('b_4600ms', 4600),
    ('c_9000ms', 9000)
  ]) {
    testWidgets('portada $nombre', (tester) async {
      tester.view.physicalSize = const Size(800, 568);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(_app(true));
      await tester.runAsync(() async {
        final ctx = tester.element(find.byType(AsistePortadaVista));
        await precacheImage(const AssetImage('assets/isotipo.png'), ctx);
      });
      for (var i = 0; i < ms ~/ 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('capturas/portada_$nombre.png'));
    });
  }

  testWidgets('portada modo técnico', (tester) async {
    tester.view.physicalSize = const Size(800, 568);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(_app(true, tecnico: true));
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(AsistePortadaVista));
      await precacheImage(const AssetImage('assets/isotipo.png'), ctx);
    });
    for (var i = 0; i < 90; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('capturas/portada_tecnico.png'));
  });

  testWidgets('portada quieta (técnico conectado)', (tester) async {
    tester.view.physicalSize = const Size(800, 568);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(_app(false));
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(AsistePortadaVista));
      await precacheImage(const AssetImage('assets/isotipo.png'), ctx);
    });
    await tester.pump(const Duration(seconds: 1));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('capturas/portada_quieta.png'));
  });
}
