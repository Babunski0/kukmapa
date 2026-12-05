import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:json_annotation/json_annotation.dart';

import '../../core/geo/raster_coords.dart';
import '../../core/utils/no_retry.dart';

part 'map_meta.g.dart';

const mapMetaAsset = 'assets/map/map_meta.json';
const tileUrlTemplate = 'assets/map/tiles/{z}/{x}/{y}.png';

/// Describes the tiled illustration; written by `tools/make_tiles.dart`.
@JsonSerializable()
class MapMeta {
  const MapMeta({
    required this.width,
    required this.height,
    required this.maxZoom,
    required this.tileSize,
    this.attribution,
    this.start,
  });

  factory MapMeta.fromJson(Map<String, dynamic> json) =>
      _$MapMetaFromJson(json);

  final int width;
  final int height;
  final int maxZoom;
  final int tileSize;

  /// Credit for the map image the app must show (licence of the source
  /// data, e.g. OpenStreetMap); `null` for our own artwork.
  final String? attribution;

  /// What the map shows when it opens; `null` shows the whole image.
  final MapStartView? start;

  RasterCoords get rasterCoords =>
      RasterCoords(width: width, height: height, maxZoom: maxZoom);

  Map<String, dynamic> toJson() => _$MapMetaToJson(this);
}

/// Opening view: centre pixel ([x], [y]) and how many image pixels of
/// width fit across the screen.
@JsonSerializable()
class MapStartView {
  const MapStartView({required this.x, required this.y, required this.width});

  factory MapStartView.fromJson(Map<String, dynamic> json) =>
      _$MapStartViewFromJson(json);

  final double x;
  final double y;
  final double width;

  Map<String, dynamic> toJson() => _$MapStartViewToJson(this);
}

final mapMetaProvider = FutureProvider<MapMeta>((ref) async {
  final json = await rootBundle.loadString(mapMetaAsset);
  return MapMeta.fromJson(jsonDecode(json) as Map<String, dynamic>);
}, retry: noRetry);
