import 'package:azan_app/features/qibla/compass_heading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compass heading reports north and east when held level', () {
    final north = tiltCompensatedCompassHeading(
      magneticX: 0,
      magneticY: 30,
      magneticZ: 40,
      gravityX: 0,
      gravityY: 0,
      gravityZ: 9.8,
    );
    final east = tiltCompensatedCompassHeading(
      magneticX: -30,
      magneticY: 0,
      magneticZ: 40,
      gravityX: 0,
      gravityY: 0,
      gravityZ: 9.8,
    );

    expect(north, closeTo(0, 0.001));
    expect(east, closeTo(90, 0.001));
  });

  test('compass heading remains correct when the phone is tilted', () {
    final heading = tiltCompensatedCompassHeading(
      magneticX: 0,
      magneticY: 30,
      magneticZ: 40,
      gravityX: 0,
      gravityY: 5,
      gravityZ: 8,
    );

    expect(heading, closeTo(0, 0.001));
  });

  test('uses the phone back when held upright', () {
    final heading = tiltCompensatedCompassHeading(
      magneticX: 0,
      magneticY: 0,
      magneticZ: -30,
      gravityX: 0,
      gravityY: 9.8,
      gravityZ: 0,
    );

    expect(heading, closeTo(0, 0.001));
  });

  test('reports east when held upright and facing east', () {
    final heading = tiltCompensatedCompassHeading(
      magneticX: -30,
      magneticY: 0,
      magneticZ: 0,
      gravityX: 0,
      gravityY: 9.8,
      gravityZ: 0,
    );

    expect(heading, closeTo(90, 0.001));
  });

  test('returns no heading when sensor vectors cannot determine north', () {
    expect(
      tiltCompensatedCompassHeading(
        magneticX: 0,
        magneticY: 0,
        magneticZ: 0,
        gravityX: 0,
        gravityY: 0,
        gravityZ: 9.8,
      ),
      isNull,
    );
  });

  test('applies east and west magnetic declination to true north', () {
    expect(
      trueNorthHeading(magneticHeading: 350, declination: 20),
      closeTo(10, 0.001),
    );
    expect(
      trueNorthHeading(magneticHeading: 10, declination: -20),
      closeTo(350, 0.001),
    );
  });
}
