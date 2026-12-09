import 'package:flutter_hbb/asiste/asiste_salud.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mide disco, SQL, impresoras y encendido sin programas externos', () {
    final r = AsisteSalud.medirEquipo();
    // ignore: avoid_print
    print(r);
    expect(r['disco_total_gb'], greaterThan(0));
    expect(r['impresoras'], isA<int>());
    expect(r['sql_estado'], contains('MSSQL'));
    expect(r['arranque'], isNotNull);
  });
}
