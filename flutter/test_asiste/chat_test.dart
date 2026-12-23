// Prueba visual del chat colorido de Asiste 1.6 (no corre en CI: está fuera de test/).
// Uso (Windows, tras aplicar la marca):
//   flutter test --update-goldens test_asiste/chat_test.dart
// Reproduce las opciones de chat_page.dart con los estilos de asiste_chat_estilo.dart.

import 'dart:io';

import 'package:dash_chat_2/dash_chat_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hbb/asiste/asiste_chat_estilo.dart';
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

final _yo = ChatUser(id: '');
final _otro = ChatUser(id: '1', firstName: 'Técnico');

Widget _chat(List<ChatMessage> mensajes) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Segoe UI', useMaterial3: false),
      home: Scaffold(
        body: Container(
          decoration: asisteChatFondo(),
          child: Column(children: [
            const AsisteChatCabecera(titulo: 'Chat con el técnico'),
            Expanded(
              child: Stack(children: [
                if (mensajes.isEmpty) const AsisteChatVacio(),
                LayoutBuilder(
                  builder: (context, c) => DashChat(
                    onSend: (_) {},
                    currentUser: _yo,
                    messages: mensajes,
                    inputOptions: InputOptions(
                      inputTextStyle: const TextStyle(
                          fontSize: 14, color: Color(0xFF0F1C2E)),
                      inputDecoration: asisteChatEntrada('Escriba un mensaje'),
                      inputToolbarStyle: asisteChatBarraEntrada(),
                      alwaysShowSend: true,
                      inputToolbarPadding:
                          const EdgeInsets.fromLTRB(10, 8, 10, 8),
                      sendButtonBuilder: (send) =>
                          AsisteBotonEnviar(alEnviar: send),
                    ),
                    messageOptions: MessageOptions(
                      showOtherUsersAvatar: false,
                      showOtherUsersName: false,
                      textColor: const Color(0xFF1E293B),
                      maxWidth: c.maxWidth * 0.7,
                      messagePadding: const EdgeInsets.fromLTRB(13, 9, 13, 7),
                      messageTextBuilder: (m, _, __) => AsisteTextoMensaje(
                          texto: m.text,
                          hora: m.createdAt,
                          propio: m.user.id.isEmpty),
                      messageDecorationBuilder: (m, _, __) =>
                          asisteBurbuja(
                              soporte: m.user.id.isNotEmpty,
                              propio: m.user.id.isEmpty),
                    ),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );

void main() {
  setUpAll(() async {
    const w = r'C:\Windows\Fonts\';
    await _fuente(
        'Segoe UI', ['${w}segoeui.ttf', '${w}segoeuib.ttf', '${w}seguisb.ttf']);
    await _fuente('Consolas', ['${w}consola.ttf', '${w}consolab.ttf']);
    final iconos = Platform.environment['MATERIAL_ICONS'];
    if (iconos != null) await _fuente('MaterialIcons', [iconos]);
  });

  testWidgets('chat con mensajes', (tester) async {
    tester.view.physicalSize = const Size(360, 560);
    tester.view.devicePixelRatio = 1;
    final h = DateTime(2026, 12, 15, 10, 30);
    await tester.pumpWidget(_chat([
      ChatMessage(
          user: _yo,
          createdAt: h.add(const Duration(minutes: 3)),
          text: 'Listo, ya veo la factura. Gracias.'),
      ChatMessage(
          user: _otro,
          createdAt: h.add(const Duration(minutes: 2)),
          text: 'Ya corregí el precio del producto. Revise la factura 001-002-345.'),
      ChatMessage(
          user: _yo,
          createdAt: h.add(const Duration(minutes: 1)),
          text: 'Buenos días, no me deja facturar.'),
      ChatMessage(
          user: _otro,
          createdAt: h,
          text: 'Hola, soy el técnico de SacfinPro. ¿En qué le ayudo?'),
    ]));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('capturas/chat_mensajes.png'));
  });

  testWidgets('chat vacío', (tester) async {
    tester.view.physicalSize = const Size(360, 560);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(_chat(const []));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('capturas/chat_vacio.png'));
  });

  testWidgets('QR ampliado', (tester) async {
    tester.view.physicalSize = const Size(500, 460);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'Segoe UI', useMaterial3: false),
        home: const Scaffold(
            body: Center(
                child: AsisteQrAcceso(codigo: '153872668', clave: 'i9vdsu')))));
    await tester.tap(find.byType(AsisteQrAcceso));
    await tester.pumpAndSettle();
    expect(find.text('Escanee con el celular'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('capturas/qr_ampliado.png'));
  });
}
