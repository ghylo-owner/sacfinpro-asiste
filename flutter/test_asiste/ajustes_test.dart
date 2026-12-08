// Prueba visual de la pantalla de Ajustes de Asiste 1.3.1.
// Uso (Windows, tras aplicar la marca):
//   flutter test --update-goldens test_asiste/ajustes_test.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hbb/asiste/asiste_ajustes_vista.dart';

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

Widget _radio(String texto, int valor) => Row(children: [
      Radio<int>(value: valor, groupValue: 3, onChanged: (_) {}),
      const SizedBox(width: 5),
      Text(texto, style: const TextStyle(fontSize: 14)),
    ]).paddingLeft();

extension on Widget {
  Widget paddingLeft() =>
      Padding(padding: const EdgeInsets.only(left: 10), child: this);
}

Widget _pagina() {
  const items = [
    (Icons.settings, 'General'),
    (Icons.lock_outline, 'Seguridad'),
    (Icons.link, 'Red'),
    (Icons.desktop_windows_outlined, 'Pantalla'),
    (Icons.person_outline, 'Cuenta'),
    (Icons.print_outlined, 'Impresora'),
    (Icons.info_outline, 'Acerca de'),
  ];
  return Builder(
    builder: (context) => Theme(
      data: asisteTemaAjustes(Theme.of(context)),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Row(children: [
          SizedBox(
            width: 210,
            child: Column(children: [
              const AsisteCabeceraAjustes(),
              for (var i = 0; i < items.length; i++)
                AsisteItemAjustes(
                    icono: items[i].$1, texto: items[i].$2, elegido: i == 0),
            ]),
          ),
          const VerticalDivider(width: 1, color: Color(0xFFE2E8F0)),
          Expanded(
            child: Container(
              color: kAjustesFondo,
              child: ListView(children: [
                AsisteTarjetaAjustes(titulo: 'Servicio', hijos: [
                  Row(children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 15),
                      child: ElevatedButton(
                          onPressed: () {},
                          child: const Text('Detener').marginSym()),
                    ),
                  ]),
                ]),
                AsisteTarjetaAjustes(titulo: 'Tema', hijos: [
                  _radio('Claro', 1),
                  _radio('Oscuro', 2),
                  _radio('Tema del sistema', 3),
                ]),
                AsisteTarjetaAjustes(titulo: 'Idioma', hijos: [
                  Container(
                    margin: const EdgeInsets.only(left: 15),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                        borderRadius: BorderRadius.circular(8)),
                    child: const Row(children: [
                      Expanded(child: Text('Predeterminado')),
                      Icon(Icons.keyboard_arrow_down),
                    ]),
                  ),
                ]),
                AsisteTarjetaAjustes(titulo: 'Códec de hardware', hijos: [
                  Row(children: [
                    Checkbox(value: true, onChanged: (_) {}),
                    const SizedBox(width: 5),
                    const Text('Habilitar códec por hardware'),
                  ]).paddingLeft(),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    ),
  );
}

extension on Text {
  Widget marginSym() =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 15), child: this);
}

void main() {
  setUpAll(() async {
    const w = r'C:\Windows\Fonts\';
    await _fuente(
        'Segoe UI', ['${w}segoeui.ttf', '${w}segoeuib.ttf', '${w}seguisb.ttf']);
    final iconos = Platform.environment['MATERIAL_ICONS'];
    if (iconos != null) await _fuente('MaterialIcons', [iconos]);
  });

  testWidgets('ajustes', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Segoe UI', useMaterial3: false),
      home: _pagina(),
    ));
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(Scaffold));
      await precacheImage(const AssetImage('assets/isotipo.png'), ctx);
      await Future.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('capturas/ajustes.png'));
  });
}
