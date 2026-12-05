import 'dart:convert';

import 'package:json_annotation/json_annotation.dart';

part 'control_point.g.dart';

/// Same place measured on the ground (WGS84) and on the illustration (px).
/// Pure Dart, shared with tools/check_control_points.dart.
@JsonSerializable(createToJson: false)
class ControlPoint {
  const ControlPoint({
    required this.id,
    required this.lat,
    required this.lon,
    required this.px,
    required this.py,
    this.note = '',
  });

  factory ControlPoint.fromJson(Map<String, dynamic> json) =>
      _$ControlPointFromJson(json);

  final String id;
  final double lat;
  final double lon;
  final double px;
  final double py;
  final String note;
}

/// Parses `control_points.json`; throws [FormatException] on bad data.
List<ControlPoint> parseControlPoints(String json) {
  final decoded = jsonDecode(json);
  if (decoded is! List) {
    throw const FormatException('control_points.json must be a JSON array');
  }
  final points = [
    for (final item in decoded)
      ControlPoint.fromJson(item as Map<String, dynamic>),
  ];
  final ids = <String>{};
  for (final p in points) {
    if (!ids.add(p.id)) {
      throw FormatException('Duplicate control point: ${p.id}');
    }
  }
  return List.unmodifiable(points);
}
