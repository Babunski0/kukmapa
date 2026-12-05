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
);

Map<String, dynamic> _$MapMetaToJson(MapMeta instance) => <String, dynamic>{
  'width': instance.width,
  'height': instance.height,
  'maxZoom': instance.maxZoom,
  'tileSize': instance.tileSize,
  'attribution': instance.attribution,
};
