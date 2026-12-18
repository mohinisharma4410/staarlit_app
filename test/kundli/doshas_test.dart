import 'package:flutter_test/flutter_test.dart';
import 'package:starlit/features/kundli/domain/doshas.dart';
import 'package:starlit/features/kundli/domain/moon_profile.dart';

MoonProfile moon(int rashi, int nakshatra, [int pada = 1]) =>
    MoonProfile(rashi: rashi, nakshatra: nakshatra, pada: pada, degreeInSign: 1);

void main() {
  // Same cases as functions/tests/test_doshas.py, so both engines agree.
  test('Nadi exceptions', () {
    expect(Doshas.nadi(moon(0, 0), moon(0, 1)), 'ok');
    expect(Doshas.nadi(moon(1, 2, 2), moon(1, 3, 1)), 'cancelled');
    expect(Doshas.nadi(moon(0, 0, 1), moon(0, 0, 3)), 'cancelled');
    expect(Doshas.nadi(moon(0, 0, 2), moon(0, 0, 2)), 'dosha');
    expect(Doshas.nadi(moon(0, 0), moon(2, 5)), 'dosha');
  });

  test('Bhakoot exceptions', () {
    expect(Doshas.bhakoot(moon(0, 0), moon(1, 3)), 'dosha');
    expect(Doshas.bhakoot(moon(0, 0), moon(6, 14)), 'ok');
    expect(Doshas.bhakoot(moon(0, 0), moon(5, 12)), 'dosha');
    expect(Doshas.bhakoot(moon(0, 0), moon(7, 17)), 'cancelled');
    expect(Doshas.bhakoot(moon(0, 0), moon(4, 9)), 'cancelled');
    expect(Doshas.bhakoot(moon(4, 9), moon(0, 0)), 'cancelled');
  });

  test('Manglik is pair-level', () {
    expect(Doshas.mars(a: false, b: false), 'clear');
    expect(Doshas.mars(a: true, b: true), 'balanced');
    expect(Doshas.mars(a: true, b: false), 'mismatch');
  });
}
