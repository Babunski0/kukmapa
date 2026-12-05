// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'control_point.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ControlPoint _$ControlPointFromJson(Map<String, dynamic> json) => ControlPoint(
  id: json['id'] as String,
  lat: (json['lat'] as num).toDouble(),
  lon: (json['lon'] as num).toDouble(),
  px: (json['px'] as num).toDouble(),
  py: (json['py'] as num).toDouble(),
  note: json['note'] as String? ?? '',
);
