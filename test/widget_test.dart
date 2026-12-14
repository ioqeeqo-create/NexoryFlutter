import 'package:flutter_test/flutter_test.dart';
import 'package:nexory/models/track.dart';

void main() {
  test('Track key normalizes source aliases', () {
    const t = Track(id: '123', source: 'ya', title: 'Test', artist: 'Artist');
    expect(t.key, 'yandex:123');
  });
}
