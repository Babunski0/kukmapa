/// One position report from a [LocationSource]. Pure Dart.
class UserFix {
  const UserFix({
    required this.lat,
    required this.lon,
    required this.accuracy,
    required this.timestamp,
    this.speed,
    this.heading,
  });

  /// WGS84 degrees.
  final double lat;
  final double lon;

  /// Horizontal accuracy radius, metres.
  final double accuracy;

  /// Metres per second; `null` when unknown.
  final double? speed;

  /// Direction of travel, degrees clockwise from north; `null` when unknown
  /// (standing still, or the source does not provide it).
  final double? heading;

  final DateTime timestamp;

  @override
  String toString() =>
      'UserFix($lat, $lon, ±${accuracy.toStringAsFixed(1)} m'
      '${heading == null ? '' : ', ${heading!.toStringAsFixed(0)}°'})';
}
