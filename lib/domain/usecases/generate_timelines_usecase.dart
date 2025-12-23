import '../entities/location_point.dart';
import '../entities/location_timeline_entry.dart';
import 'calculate_distance_usecase.dart';

/// Groups location points into timeline entries with 2–5 minute intervals
/// and calculates distance per entry.
class GenerateTimelinesUseCase {
  final CalculateDistanceUseCase _calculateDistance;

  GenerateTimelinesUseCase(this._calculateDistance);

  List<LocationTimelineEntry> call(List<LocationPoint> sortedPoints) {
    if (sortedPoints.isEmpty) return [];

    final entries = <LocationTimelineEntry>[];
    var buffer = <LocationPoint>[];

    LocationPoint? lastPoint;
    for (final point in sortedPoints) {
      if (buffer.isEmpty) {
        buffer.add(point);
        lastPoint = point;
        continue;
      }

      final lastInBuffer = buffer.last;
      final diffMinutes =
          point.timestamp.difference(lastInBuffer.timestamp).inMinutes;

      // If interval exceeds 5 minutes, flush current buffer as timeline entry.
      if (diffMinutes >= 5) {
        final entry = _toTimelineEntry(buffer);
        if (entry != null) {
          entries.add(entry);
        }
        buffer = [point];
      } else {
        buffer.add(point);
      }

      lastPoint = point;
    }

    // Flush remaining buffer if interval >= 2 minutes.
    if (buffer.length >= 2) {
      final totalMinutes =
          buffer.last.timestamp.difference(buffer.first.timestamp).inMinutes;
      if (totalMinutes >= 2) {
        final entry = _toTimelineEntry(buffer);
        if (entry != null) {
          entries.add(entry);
        }
      }
    }

    return entries;
  }

  LocationTimelineEntry? _toTimelineEntry(List<LocationPoint> points) {
    if (points.length < 2) return null;

    var distance = 0.0;
    for (var i = 1; i < points.length; i++) {
      distance += _calculateDistance(
        startLat: points[i - 1].latitude,
        startLng: points[i - 1].longitude,
        endLat: points[i].latitude,
        endLng: points[i].longitude,
      );
    }

    return LocationTimelineEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      employeeId: points.first.employeeId,
      startTime: points.first.timestamp,
      endTime: points.last.timestamp,
      distanceMeters: distance,
      points: List.unmodifiable(points),
    );
  }
}
