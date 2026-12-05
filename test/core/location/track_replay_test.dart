import 'package:flutter_test/flutter_test.dart';
import 'package:lovcen_mapa/core/geo/local_enu.dart';
import 'package:lovcen_mapa/core/location/gpx.dart';
import 'package:lovcen_mapa/core/location/simulated_sources.dart';
import 'package:lovcen_mapa/core/location/track_replay.dart';

const enu = LocalEnu(42.4, 18.8);
GpxPoint pt(double east, double north, [DateTime? time]) {
  final p = enu.toLatLon(east, north);
  return GpxPoint(p.lat, p.lon, time);
}

final t0 = DateTime.utc(2027, 6, 1, 10);

void main() {
  group('parseGpx', () {
    test('track points with optional time, both quote styles', () {
      final pts = parseGpx('''
<?xml version="1.0"?>
<gpx version="1.1" creator="test"><trk><trkseg>
  <trkpt lat="42.4" lon="18.8"><ele>1348</ele><time>2027-06-01T10:00:00Z</time></trkpt>
  <trkpt lon='18.81' lat='42.41'/>
</trkseg></trk></gpx>''');
      expect(pts, hasLength(2));
      expect(pts.first.time, DateTime.utc(2027, 6, 1, 10));
      expect(pts.last.lat, 42.41);
      expect(pts.last.lon, 18.81);
      expect(pts.last.time, isNull);
    });

    test('route points', () {
      expect(
        parseGpx('<rte><rtept lat="1" lon="2"/><rtept lat="3" lon="4"/></rte>'),
        hasLength(2),
      );
    });

    test('rejects files without a usable track', () {
      expect(() => parseGpx('<gpx/>'), throwsFormatException);
      expect(
        () => parseGpx('<trkpt lat="1"/><trkpt lat="2" lon="3"/>'),
        throwsFormatException,
      );
    });
  });

  group('TrackReplay', () {
    // 140 m east, then 140 m north: 100 s each at 1.4 m/s.
    final replay = TrackReplay([pt(0, 0), pt(140, 0), pt(140, 140)]);

    Enu at(int seconds) {
      final f = replay.fixAt(Duration(seconds: seconds), timestamp: t0);
      return enu.toEnu(f.lat, f.lon);
    }

    test('walks at walking speed without timestamps', () {
      expect(replay.duration, const Duration(seconds: 200));
      expect(at(50).east, closeTo(70, 0.01));
      expect(at(150).north, closeTo(70, 0.01));
      expect(at(150).east, closeTo(140, 0.01));
    });

    test('heading and speed follow the segment', () {
      final east = replay.fixAt(const Duration(seconds: 10), timestamp: t0);
      expect(east.heading, closeTo(90, 1e-6));
      expect(east.speed, closeTo(1.4, 1e-9));
      final north = replay.fixAt(const Duration(seconds: 110), timestamp: t0);
      expect(north.heading, closeTo(0, 1e-6));
    });

    test('loops after the end', () {
      expect(at(250).east, closeTo(at(50).east, 1e-6));
    });

    test('uses GPX timestamps of a real recording', () {
      final timed = TrackReplay([
        pt(0, 0, t0),
        pt(100, 0, t0.add(const Duration(seconds: 20))),
      ]);
      expect(timed.duration, const Duration(seconds: 20));
      final f = timed.fixAt(const Duration(seconds: 10), timestamp: t0);
      expect(enu.toEnu(f.lat, f.lon).east, closeTo(50, 0.01));
      expect(f.speed, closeTo(5, 1e-9));
    });

    test('bearing covers all quadrants', () {
      const o = (east: 0.0, north: 0.0);
      expect(bearing(o, (east: 0, north: 1)), closeTo(0, 1e-9));
      expect(bearing(o, (east: 1, north: 0)), closeTo(90, 1e-9));
      expect(bearing(o, (east: 0, north: -1)), closeTo(180, 1e-9));
      expect(bearing(o, (east: -1, north: 0)), closeTo(270, 1e-9));
    });
  });

  group('simulated sources', () {
    test('GPX replay emits fixes faster with a speed factor', () async {
      final source = GpxReplaySource(
        TrackReplay([pt(0, 0), pt(140, 0)]),
        speed: 20,
        tick: const Duration(milliseconds: 1),
        clock: () => t0,
      );
      final fixes = await source.watch().take(3).toList();
      // 20x: each 1 ms tick advances 20 ms of track time = 0.028 m.
      final e = [for (final f in fixes) enu.toEnu(f.lat, f.lon).east];
      expect(e[0], closeTo(0, 1e-6));
      expect(e[2], closeTo(2 * 0.02 * 1.4, 1e-6));
      expect(fixes.first.accuracy, 5);
    });

    test('manual taps carry a heading from the previous tap', () async {
      final source = ManualTapSource(clock: () => t0);
      final fixes = source.watch().take(2).toList();
      final a = enu.toLatLon(0, 0);
      final b = enu.toLatLon(10, 0);
      source
        ..place(a.lat, a.lon)
        ..place(b.lat, b.lon);
      final got = await fixes;
      expect(got.first.heading, isNull);
      expect(got.last.heading, closeTo(90, 1e-6));
      // A late listener gets the last position right away.
      expect((await source.watch().first).lon, b.lon);
      await source.dispose();
    });
  });
}
