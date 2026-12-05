import 'package:json_annotation/json_annotation.dart';

import 'localized_text.dart';

part 'poi.g.dart';

const placeholderPoiImage = 'assets/images/poi/placeholder.png';

@JsonEnum(fieldRename: FieldRename.snake)
enum PoiCategory {
  activity,
  food,
  shop,
  family,
  trail,
  viewpoint,
  service,
  transport,
}

@JsonEnum(fieldRename: FieldRename.snake)
enum PoiStatus { open, closed, comingSoon }

/// Where a POI is: a pixel of the illustration or a GPS fix.
sealed class PoiPosition {
  const PoiPosition();

  factory PoiPosition.fromJson(Map<String, dynamic> json) =>
      switch (json['type']) {
        'px' => PixelPosition.fromJson(json),
        'gps' => GpsPosition.fromJson(json),
        final type => throw FormatException('Unknown pos.type: $type'),
      };
}

/// Pixel on the original illustration (origin top-left, y down).
@JsonSerializable(createToJson: false)
class PixelPosition extends PoiPosition {
  const PixelPosition({required this.x, required this.y});

  factory PixelPosition.fromJson(Map<String, dynamic> json) =>
      _$PixelPositionFromJson(json);

  final double x;
  final double y;
}

/// WGS84 position; converted to pixels by georeferencing (phase 3).
@JsonSerializable(createToJson: false)
class GpsPosition extends PoiPosition {
  const GpsPosition({required this.lat, required this.lon});

  factory GpsPosition.fromJson(Map<String, dynamic> json) =>
      _$GpsPositionFromJson(json);

  final double lat;
  final double lon;
}

/// A point of interest on the plateau. Schema: docs/DATA_FORMAT.md.
@JsonSerializable(createToJson: false)
class Poi {
  const Poi({
    required this.id,
    required this.category,
    required this.name,
    required this.pos,
    this.description,
    this.hours,
    this.price,
    this.notes,
    this.status = PoiStatus.open,
    this.image = placeholderPoiImage,
  });

  factory Poi.fromJson(Map<String, dynamic> json) => _$PoiFromJson(json);

  final String id;
  final PoiCategory category;
  final LocalizedText name;
  final PoiPosition pos;
  final LocalizedText? description;
  final LocalizedText? hours;
  final LocalizedText? price;
  final LocalizedText? notes;
  final PoiStatus status;
  final String image;
}
