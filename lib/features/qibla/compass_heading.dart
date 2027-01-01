import 'dart:math' as math;

double? tiltCompensatedCompassHeading({
  required double magneticX,
  required double magneticY,
  required double magneticZ,
  required double gravityX,
  required double gravityY,
  required double gravityZ,
}) {
  final gravityMagnitude = math.sqrt(
    gravityX * gravityX + gravityY * gravityY + gravityZ * gravityZ,
  );
  if (gravityMagnitude < 1e-6) return null;

  final ax = gravityX / gravityMagnitude;
  final ay = gravityY / gravityMagnitude;
  final az = gravityZ / gravityMagnitude;

  var eastX = magneticY * az - magneticZ * ay;
  var eastY = magneticZ * ax - magneticX * az;
  var eastZ = magneticX * ay - magneticY * ax;
  final eastMagnitude = math.sqrt(
    eastX * eastX + eastY * eastY + eastZ * eastZ,
  );
  if (eastMagnitude < 1e-6) return null;
  eastX /= eastMagnitude;
  eastY /= eastMagnitude;
  eastZ /= eastMagnitude;

  final northY = az * eastX - ax * eastZ;
  final horizontalProjection = math.sqrt(eastY * eastY + northY * northY);
  if (horizontalProjection >= 0.25) {
    final heading = math.atan2(eastY, northY) * 180 / math.pi;
    return (heading + 360) % 360;
  }

  final northZ = ax * eastY - ay * eastX;
  final backProjection = math.sqrt(eastZ * eastZ + northZ * northZ);
  if (backProjection < 0.25) return null;

  final heading = math.atan2(-eastZ, -northZ) * 180 / math.pi;
  return (heading + 360) % 360;
}

double trueNorthHeading({
  required double magneticHeading,
  required double declination,
}) {
  final heading = (magneticHeading + declination) % 360;
  return heading < 0 ? heading + 360 : heading;
}
