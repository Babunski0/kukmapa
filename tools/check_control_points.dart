// Checks field-measured control points before they go into the app.
//
// Usage (from the project root):
//   dart run tools/check_control_points.dart [control_points.json]
// Default file: assets/data/control_points.json.
//
// Uses the same fitting code as the app (lib/core/geo). For every point it
// prints the residual and the RMSE of the fit without that point, and names
// a point whose removal makes the fit much better.
// Exit code 1 when no transform can be fitted.
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:lovcen_mapa/core/geo/affine_geo_transform.dart';
import 'package:lovcen_mapa/core/geo/control_point.dart';
import 'package:lovcen_mapa/core/geo/geo_transform.dart';

void main(List<String> args) {
  final file = File(
    args.isNotEmpty ? args.first : 'assets/data/control_points.json',
  );
  if (!file.existsSync()) {
    stderr.writeln('File not found: ${file.path}');
    exit(66);
  }

  final List<ControlPoint> points;
  final AffineGeoTransform fit;
  try {
    points = parseControlPoints(file.readAsStringSync());
    fit = AffineGeoTransform.fit(points);
  } on FormatException catch (e) {
    stderr.writeln('Invalid file: ${e.message}');
    exit(65);
  } on GeoFitException catch (e) {
    stderr.writeln('Cannot fit: ${e.message}');
    exit(1);
  }

  final mpp = fit.metersPerPixel;
  print('${points.length} control points from ${file.path}');
  print('Scale: ${mpp.toStringAsFixed(3)} m per pixel');
  print(
    'RMSE:  ${fit.rmsePx.toStringAsFixed(2)} px '
    '(${(fit.rmsePx * mpp).toStringAsFixed(2)} m)',
  );
  print('');

  // RMSE of the fit without each point. A wrongly measured point drags the
  // whole fit, so removing it shrinks the RMSE much more than removing any
  // other point (its own residual alone is often not the largest).
  final without = <String, double?>{
    for (final p in points) p.id: _rmseWithoutPx(points, p),
  };
  const header = 'id          dx px    dy px   |r| px    |r| m  RMSE w/o  note';
  print(header);
  print('-' * header.length);
  for (final r in fit.residuals) {
    final w = without[r.point.id];
    print(
      '${r.point.id.padRight(10)}'
      '${_num(r.dx)}${_num(r.dy)}${_num(r.distancePx)}'
      '${_num(r.distancePx * mpp)}'
      '${w == null ? '        -' : _num(w)}'
      '  ${r.point.note}',
    );
  }

  final candidates = without.entries.where((e) => e.value != null).toList()
    ..sort((a, b) => a.value!.compareTo(b.value!));
  print('');
  if (candidates.isNotEmpty &&
      fit.rmsePx > _suspectRmsePx &&
      candidates.first.value! < fit.rmsePx / 3) {
    final s = candidates.first;
    print(
      'CHECK ${s.key}: without it RMSE drops from '
      '${fit.rmsePx.toStringAsFixed(1)} to ${s.value!.toStringAsFixed(1)} px. '
      'Re-measure it.',
    );
  } else {
    print('No single suspicious point.');
  }
  if (points.length < 5) {
    print('');
    print(
      'Tip: 5-6 points spread around the plateau edge give a reliable fit.',
    );
  }
}

/// Above this RMSE (px) the checker looks for one bad point.
const _suspectRmsePx = 2.0;

/// RMSE when the transform is fitted without [left]; `null` when the
/// remaining points cannot define a transform.
double? _rmseWithoutPx(List<ControlPoint> points, ControlPoint left) {
  try {
    return AffineGeoTransform.fit([
      for (final p in points)
        if (p.id != left.id) p,
    ]).rmsePx;
  } on GeoFitException {
    return null;
  }
}

String _num(double v) => v.toStringAsFixed(2).padLeft(9);
