import 'dart:io';

import 'package:flutter_hbb/asiste/asiste_grabaciones_limpieza.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  final ahora = DateTime(2026, 12, 22);

  File crear(String nombre, int dias) {
    final f = File('${dir.path}/$nombre')
      ..createSync(recursive: true)
      ..writeAsStringSync('x');
    f.setLastModifiedSync(ahora.subtract(Duration(days: dias)));
    return f;
  }

  setUp(() => dir = Directory.systemTemp.createTempSync('asiste_grab_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('solo borra grabaciones de Asiste vencidas', () async {
    final vieja = crear('outgoing_123_20261101_display0_vp9.webm', 40);
    final entrante = crear('incoming_123_20261101_display0_h264.mp4', 31);
    final reciente = crear('outgoing_123_20261215_display0_vp9.webm', 7);
    final ajena = crear('boda.mp4', 400);
    Directory('${dir.path}/outgoing_carpeta.webm').createSync();
    expect(await asisteLimpiarGrabaciones(dir, 30, ahora: ahora), 2);
    expect(vieja.existsSync(), isFalse);
    expect(entrante.existsSync(), isFalse);
    expect(reciente.existsSync(), isTrue);
    expect(ajena.existsSync(), isTrue);
  });

  test('entra solo en las carpetas AAAA-MM/equipo', () async {
    const v = 'outgoing_1_20261101_display0_vp9.webm';
    final vieja = crear('2026-11/111/$v', 40);
    final viejaMixta = crear('2026-12/222/$v', 40);
    final reciente = crear('2026-12/222/outgoing_1_b_vp9.webm', 1);
    final ajena = crear('Mis videos/111/$v', 400);
    final honda = crear('2026-11/333/otra/$v', 400);
    expect(await asisteLimpiarGrabaciones(dir, 30, ahora: ahora), 2);
    expect(vieja.parent.existsSync(), isFalse);
    expect(viejaMixta.existsSync(), isFalse);
    expect(reciente.existsSync(), isTrue);
    expect(ajena.existsSync(), isTrue);
    expect(honda.existsSync(), isTrue);
  });

  test('sin plazo no borra nada', () async {
    final f = crear('outgoing_1_x.webm', 900);
    expect(await asisteLimpiarGrabaciones(dir, 0, ahora: ahora), 0);
    expect(f.existsSync(), isTrue);
  });
}
