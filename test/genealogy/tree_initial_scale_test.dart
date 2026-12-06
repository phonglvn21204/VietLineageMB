import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/presentation/genealogy/widgets/family_graph_canvas.dart';

void main() {
  const phone = Size(411, 640);

  test('large tree opens at 100% so names stay readable', () {
    // A 27-member demo tree is far wider than the phone; the old framing
    // clamped to 0.55 and rendered 13 sp names at about 7 sp.
    expect(initialTreeScale(phone, 3200, 1400), 1.0);
  });

  test('tree that fits at a readable zoom is shown whole', () {
    expect(initialTreeScale(phone, 450, 500), closeTo(411 / 450, 0.0001));
    expect(initialTreeScale(phone, 300, 400), 1.0);
  });

  test('never starts below the readable zoom', () {
    for (final width in [500.0, 800.0, 1600.0, 6400.0]) {
      expect(
        initialTreeScale(phone, width, 900),
        greaterThanOrEqualTo(minReadableTreeScale),
      );
    }
  });
}
