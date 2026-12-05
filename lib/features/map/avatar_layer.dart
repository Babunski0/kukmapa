import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// The user on the map: a placeholder avatar (dot, plus an arrow when the
/// direction is known) inside the accuracy circle. Moves smoothly between
/// fixes instead of jumping.
class UserAvatarLayer extends StatefulWidget {
  const UserAvatarLayer({
    super.key,
    required this.point,
    required this.heading,
    required this.accuracyPx,
    required this.maxZoom,
  });

  final LatLng point;

  /// Degrees clockwise from north (= up on the illustration); `null` when
  /// unknown.
  final double? heading;

  /// Accuracy radius in illustration pixels (native resolution).
  final double accuracyPx;

  /// Zoom level at which one illustration pixel is one map pixel.
  final int maxZoom;

  /// Time to glide from one fix to the next.
  static const glide = Duration(milliseconds: 500);
  static const size = 44.0;

  @override
  State<UserAvatarLayer> createState() => _UserAvatarLayerState();
}

class _UserAvatarLayerState extends State<UserAvatarLayer>
    with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(
    vsync: this,
    duration: UserAvatarLayer.glide,
    value: 1,
  );
  late LatLng _from = widget.point;
  late double? _headingFrom = widget.heading;
  late double _accuracyFrom = widget.accuracyPx;

  @override
  void didUpdateWidget(UserAvatarLayer old) {
    super.didUpdateWidget(old);
    if (old.point != widget.point ||
        old.heading != widget.heading ||
        old.accuracyPx != widget.accuracyPx) {
      // Start from wherever the avatar is drawn right now.
      final t = Curves.easeInOut.transform(_anim.value);
      _from = _lerpPoint(_from, old.point, t);
      _headingFrom = _lerpHeading(_headingFrom, old.heading, t);
      _accuracyFrom = _accuracyFrom + (old.accuracyPx - _accuracyFrom) * t;
      _anim.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zoom = MapCamera.of(context).zoom;
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_anim.value);
        final point = _lerpPoint(_from, widget.point, t);
        final heading = _lerpHeading(_headingFrom, widget.heading, t);
        final accuracy =
            _accuracyFrom + (widget.accuracyPx - _accuracyFrom) * t;
        final radius = accuracy * math.pow(2, zoom - widget.maxZoom);
        return Stack(
          fit: StackFit.expand,
          children: [
            CircleLayer(
              circles: [
                CircleMarker(
                  point: point,
                  radius: radius.toDouble(),
                  color: AppColors.sky.withValues(alpha: 0.18),
                  borderColor: AppColors.sky.withValues(alpha: 0.7),
                  borderStrokeWidth: 1.5,
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  key: const ValueKey('user-avatar'),
                  point: point,
                  width: UserAvatarLayer.size,
                  height: UserAvatarLayer.size,
                  child: AvatarIcon(heading: heading),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  static LatLng _lerpPoint(LatLng a, LatLng b, double t) => LatLng(
    a.latitude + (b.latitude - a.latitude) * t,
    a.longitude + (b.longitude - a.longitude) * t,
  );

  /// Turns the short way round (350° -> 10° passes through north).
  static double? _lerpHeading(double? a, double? b, double t) {
    if (a == null || b == null) return b;
    final delta = ((b - a + 540) % 360) - 180;
    return (a + delta * t + 360) % 360;
  }
}

/// Placeholder avatar until the real sprite exists.
class AvatarIcon extends StatelessWidget {
  const AvatarIcon({super.key, this.heading});

  final double? heading;

  @override
  Widget build(BuildContext context) {
    final dot = Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: AppColors.sky,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
      ),
    );
    final h = heading;
    if (h == null) return Center(child: dot);
    return Transform.rotate(
      angle: h * math.pi / 180,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            top: -4,
            child: Icon(Icons.navigation, size: 20, color: AppColors.sky),
          ),
          dot,
        ],
      ),
    );
  }
}
