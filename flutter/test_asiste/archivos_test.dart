// Prueba visual de la transferencia de archivos de Asiste 1.5.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/asiste/asiste_archivos_vista.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _fuente(String familia, List<String> archivos) async {
  final f = FontLoader(familia);
  for (final a in archivos) {
    if (File(a).existsSync()) f.addFont(Future.value(ByteData.view(File(a).readAsBytesSync().buffer)));
  }
  await f.load();
}

Widget _lado(bool local) => Expanded(
    flex: 3,
    child: Builder(
        builder: (c) => Container(
            margin: const EdgeInsets.fromLTRB(12, 12, 4, 12),
            padding: const EdgeInsets.all(12),
            decoration: asisteMarcoArchivos(c, local),
            child: Column(children: [
              AsisteEquipoArchivos(local: local, icono: const Icon(Icons.window, color: Colors.white)),
            ]))));

void main() {
  for (final oscuro in [false, true]) {
    for (final ancho in [1100.0, 640.0]) {
      testWidgets('archivos ${oscuro ? 'oscuro' : 'claro'} $ancho', (t) async {
        await _fuente('Segoe UI', [r'C:\Windows\Fonts\segoeui.ttf', r'C:\Windows\Fonts\segoeuib.ttf']);
        t.view.physicalSize = Size(ancho, 420);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'Segoe UI', brightness: oscuro ? Brightness.dark : Brightness.light),
            home: Builder(
                builder: (c) => Theme(
                    data: asisteTemaArchivos(Theme.of(c)),
                    child: Scaffold(
                        backgroundColor: asisteTemaArchivos(Theme.of(c)).scaffoldBackgroundColor,
                        body: Column(children: [
                          const AsisteCabeceraArchivos(codigo: '57996578'),
                          Expanded(
                              child: Row(children: [
                            _lado(true),
                            _lado(false),
                            const Expanded(flex: 2, child: AsisteSinTransferencias())
                          ]))
                        ]))))));
        expect(t.takeException(), isNull);
        if (!oscuro && ancho > 1000) {
          await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/archivos.png'));
        }
      });
    }
  }
}
