// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'poi.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PixelPosition _$PixelPositionFromJson(Map<String, dynamic> json) =>
    PixelPosition(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
    );

GpsPosition _$GpsPositionFromJson(Map<String, dynamic> json) => GpsPosition(
  lat: (json['lat'] as num).toDouble(),
  lon: (json['lon'] as num).toDouble(),
);

Poi _$PoiFromJson(Map<String, dynamic> json) => Poi(
  id: json['id'] as String,
  category: $enumDecode(_$PoiCategoryEnumMap, json['category']),
  name: LocalizedText.fromJson(json['name']),
  pos: PoiPosition.fromJson(json['pos'] as Map<String, dynamic>),
  description: json['description'] == null
      ? null
      : LocalizedText.fromJson(json['description']),
  hours: json['hours'] == null ? null : LocalizedText.fromJson(json['hours']),
  price: json['price'] == null ? null : LocalizedText.fromJson(json['price']),
  notes: json['notes'] == null ? null : LocalizedText.fromJson(json['notes']),
  status:
      $enumDecodeNullable(_$PoiStatusEnumMap, json['status']) ?? PoiStatus.open,
  image: json['image'] as String? ?? placeholderPoiImage,
);

const _$PoiCategoryEnumMap = {
  PoiCategory.activity: 'activity',
  PoiCategory.food: 'food',
  PoiCategory.shop: 'shop',
  PoiCategory.family: 'family',
  PoiCategory.trail: 'trail',
  PoiCategory.viewpoint: 'viewpoint',
  PoiCategory.service: 'service',
  PoiCategory.transport: 'transport',
};

const _$PoiStatusEnumMap = {
  PoiStatus.open: 'open',
  PoiStatus.closed: 'closed',
  PoiStatus.comingSoon: 'coming_soon',
};
