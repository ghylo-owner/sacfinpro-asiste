import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Peer peer(String? lanOnline) => Peer.fromJson({
        'id': '130620968',
        'hostname': 'equipo',
        if (lanOnline != null) 'lan_online': lanOnline,
      });

  test('a peer that answered the LAN search is nearby', () {
    expect(peer('true').lanOnline, isTrue);
    expect(Peer.copy(peer('true')).lanOnline, isTrue);
  });

  test('a peer that did not answer is not nearby', () {
    expect(peer('false').lanOnline, isFalse);
    expect(peer(null).lanOnline, isFalse);
  });

  test('nearby survives the reset of the server online state', () {
    final p = peer('true')..online = false;
    expect(p.lanOnline, isTrue);
  });
}
