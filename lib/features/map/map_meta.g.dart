// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'map_meta.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MapMeta _$MapMetaFromJson(Map<String, dynamic> json) => MapMeta(
  width: (json['width'] as num).toInt(),
  height: (json['height'] as num).toInt(),
  maxZoom: (json['maxZoom'] as num).toInt(),
  tileSize: (json['tileSize'] as num).toInt(),
  attribution: json['attribution'] as String?,
  start: json['start'] == null
      ? null
      : MapStartView.fromJson(json['start'] as Map<String, dynamic>),
);

Map<String, dynamic> _$MapMetaToJson(MapMeta instance) => <String, dynamic>{
  'width': instance.width,
  'height': instance.height,
  'maxZoom': instance.maxZoom,
  'tileSize': instance.tileSize,
  'attribution': instance.attribution,
  'start': instance.start,
};

MapStartView _$MapStartViewFromJson(Map<String, dynamic> json) => MapStartView(
  x: (json['x'] as num).toDouble(),
  y: (json['y'] as num).toDouble(),
  width: (json['width'] as num).toDouble(),
);

Map<String, dynamic> _$MapStartViewToJson(MapStartView instance) =>
    <String, dynamic>{
      'x': instance.x,
      'y': instance.y,
      'width': instance.width,
    };
