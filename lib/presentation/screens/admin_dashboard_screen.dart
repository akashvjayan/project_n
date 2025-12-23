import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_osm_plugin/flutter_osm_plugin.dart';

import '../../domain/entities/location_timeline_entry.dart';
import '../../domain/repositories/location_repository.dart';

final adminDashboardControllerProvider =
    StateNotifierProvider<AdminDashboardController, AdminDashboardState>((ref) {
  throw UnimplementedError(
      'adminDashboardControllerProvider must be overridden at app root with real implementation');
});

class AdminDashboardState {
  final List<String> employeeIds;
  final String? selectedEmployeeId;
  final List<LocationTimelineEntry> selectedEmployeeTimelines;
  final DateTime selectedDate;

  const AdminDashboardState({
    required this.employeeIds,
    this.selectedEmployeeId,
    required this.selectedEmployeeTimelines,
    required this.selectedDate,
  });

  AdminDashboardState copyWith({
    List<String>? employeeIds,
    String? selectedEmployeeId,
    List<LocationTimelineEntry>? selectedEmployeeTimelines,
    DateTime? selectedDate,
  }) {
    return AdminDashboardState(
      employeeIds: employeeIds ?? this.employeeIds,
      selectedEmployeeId: selectedEmployeeId ?? this.selectedEmployeeId,
      selectedEmployeeTimelines:
          selectedEmployeeTimelines ?? this.selectedEmployeeTimelines,
      selectedDate: selectedDate ?? this.selectedDate,
    );
  }
}

class AdminDashboardController extends StateNotifier<AdminDashboardState> {
  final LocationRepository _repository;

  AdminDashboardController(this._repository)
      : super(AdminDashboardState(
          employeeIds: [],
          selectedEmployeeTimelines: [],
          selectedDate: DateTime.now(),
        )) {
    loadEmployeeIds();
  }

  Future<void> loadEmployeeIds() async {
    final ids = await _repository.getAllEmployeeIds();
    final allIds = {'demo-employee', ...ids}.toList();
    state = state.copyWith(employeeIds: allIds);
  }

  Future<void> selectEmployee(String employeeId) async {
    state = state.copyWith(selectedEmployeeId: employeeId);
    await loadTimelinesForSelectedEmployee();
  }

  Future<void> selectDate(DateTime date) async {
    state = state.copyWith(selectedDate: date);
    if (state.selectedEmployeeId != null) {
      await loadTimelinesForSelectedEmployee();
    }
  }

  Future<void> loadTimelinesForSelectedEmployee() async {
    if (state.selectedEmployeeId == null) return;
    await _repository.generateTimelinesForEmployeeAndDay(
        state.selectedEmployeeId!, state.selectedDate);
    final timelines = await _repository.getTimelinesForEmployeeAndDay(
        state.selectedEmployeeId!, state.selectedDate);
    state = state.copyWith(selectedEmployeeTimelines: timelines);
  }
}

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminDashboardControllerProvider);
    final controller = ref.read(adminDashboardControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => controller.loadTimelinesForSelectedEmployee(),
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).colorScheme.primaryContainer.withOpacity(0.1),
              Theme.of(context).colorScheme.surface,
            ],
          ),
        ),
        child: Column(
          children: [
            // Controls Section
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color:
                        Theme.of(context).colorScheme.shadow.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Employee Timeline Viewer',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Employee',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButton<String>(
                                value: state.selectedEmployeeId,
                                hint: const Text('Choose employee'),
                                isExpanded: true,
                                underline: const SizedBox(),
                                items: state.employeeIds.map((id) {
                                  return DropdownMenuItem<String>(
                                    value: id,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.person,
                                          size: 20,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Employee $id',
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 1,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    controller.selectEmployee(value);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Date',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: state.selectedDate,
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) {
                                  controller.selectDate(picked);
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color:
                                        Theme.of(context).colorScheme.outline,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      size: 20,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${state.selectedDate.month}/${state.selectedDate.day}/${state.selectedDate.year}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Map Section
            Expanded(
              flex: 2,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Theme.of(context).colorScheme.shadow.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _MapView(timelines: state.selectedEmployeeTimelines),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Timeline Section
            Expanded(
              flex: 1,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Theme.of(context).colorScheme.shadow.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.timeline,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Movement Timeline',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const Spacer(),
                          Text(
                            '${state.selectedEmployeeTimelines.length} routes',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _TimelineList(
                          timelines: state.selectedEmployeeTimelines),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _MapView extends StatefulWidget {
  final List<LocationTimelineEntry> timelines;

  const _MapView({required this.timelines});

  @override
  State<_MapView> createState() => _MapViewState();
}

class _MapViewState extends State<_MapView> {
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController(
      initMapWithUserPosition: const UserTrackingOption(
        enableTracking: false,
        unFollowUser: true,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant _MapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _renderPolylines();
  }

  Future<void> _renderPolylines() async {
    await _mapController.clearAllRoads();
    if (widget.timelines.isEmpty) return;

    for (final entry in widget.timelines) {
      if (entry.points.length < 2) continue;
      final coords = entry.points
          .map(
            (p) => GeoPoint(
              latitude: p.latitude,
              longitude: p.longitude,
            ),
          )
          .toList();
      await _mapController.drawRoadManually(
        coords,
        const RoadOption(roadColor: Colors.blue, roadWidth: 5),
      );
    }

    if (widget.timelines.isNotEmpty &&
        widget.timelines.first.points.isNotEmpty) {
      final firstPoint = widget.timelines.first.points.first;
      await _mapController.moveTo(
        GeoPoint(
          latitude: firstPoint.latitude,
          longitude: firstPoint.longitude,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return OSMFlutter(
      controller: _mapController,
      osmOption: OSMOption(
        zoomOption: const ZoomOption(
          initZoom: 15,
          minZoomLevel: 3,
          maxZoomLevel: 19,
        ),
        userLocationMarker: UserLocationMaker(
          personMarker: const MarkerIcon(
            icon: Icon(
              Icons.person_pin_circle,
              color: Colors.red,
              size: 64,
            ),
          ),
          directionArrowMarker: const MarkerIcon(
            icon: Icon(
              Icons.navigation,
              color: Colors.blue,
              size: 48,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }
}

class _TimelineList extends StatelessWidget {
  final List<LocationTimelineEntry> timelines;

  const _TimelineList({required this.timelines});

  @override
  Widget build(BuildContext context) {
    if (timelines.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.timeline,
              size: 48,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'No movement recorded for selected employee and date',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: timelines.length,
      itemBuilder: (context, index) {
        final entry = timelines[index];
        final distanceKm = entry.distanceMeters / 1000.0;
        final duration = entry.endTime.difference(entry.startTime);

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.route,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            title: Text(
              '${_formatTime(entry.startTime)} - ${_formatTime(entry.endTime)}',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${distanceKm.toStringAsFixed(2)} km traveled',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                Text(
                  '${duration.inMinutes} minutes',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            trailing: Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
