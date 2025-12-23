import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../domain/entities/location_timeline_entry.dart';
import '../../domain/repositories/location_repository.dart';
import '../../domain/usecases/generate_timelines_usecase.dart';
import '../../data/native_channels/location_method_channel.dart';

class LocationTrackingState {
  final bool isTracking;
  final bool isSyncing;
  final List<LocationTimelineEntry> todaysTimelines;

  const LocationTrackingState({
    required this.isTracking,
    required this.isSyncing,
    required this.todaysTimelines,
  });

  LocationTrackingState copyWith({
    bool? isTracking,
    bool? isSyncing,
    List<LocationTimelineEntry>? todaysTimelines,
  }) {
    return LocationTrackingState(
      isTracking: isTracking ?? this.isTracking,
      isSyncing: isSyncing ?? this.isSyncing,
      todaysTimelines: todaysTimelines ?? this.todaysTimelines,
    );
  }
}

class LocationTrackingController extends StateNotifier<LocationTrackingState> {
  final LocationRepository _repository;
  final GenerateTimelinesUseCase _generateTimelines;
  final String _employeeId;

  LocationTrackingController(
    this._repository,
    this._generateTimelines,
    this._employeeId,
  ) : super(const LocationTrackingState(
          isTracking: true, // Start with tracking enabled
          isSyncing: false,
          todaysTimelines: [],
        )) {
    loadTodayTimelines();
    // Automatically start tracking when controller is created
    startTracking(_employeeId);
  }

  Future<void> loadTodayTimelines() async {
    final today = DateTime.now();
    await _repository.generateTimelinesForEmployeeAndDay(_employeeId, today);
    final timelines =
        await _repository.getTimelinesForEmployeeAndDay(_employeeId, today);
    state = state.copyWith(todaysTimelines: timelines);
  }

  Future<void> startTracking(String employeeId) async {
    await LocationMethodChannel.startTracking(employeeId: employeeId);
    state = state.copyWith(isTracking: true);
  }

  Future<void> stopTracking() async {
    await LocationMethodChannel.stopTracking();
    state = state.copyWith(isTracking: false);
  }

  /// Syncs unsynced points when network is available.
  /// The actual HTTP call to backend should be implemented by the caller
  /// using [unsyncedPoints] as input.
  Future<void> syncUnsyncedPoints(Future<void> Function() syncCallback) async {
    final connectivity = await Connectivity().checkConnectivity();
    if (!connectivity.contains(ConnectivityResult.mobile) &&
        !connectivity.contains(ConnectivityResult.wifi)) {
      return;
    }

    state = state.copyWith(isSyncing: true);
    try {
      await syncCallback();
    } finally {
      state = state.copyWith(isSyncing: false);
    }
  }
}
