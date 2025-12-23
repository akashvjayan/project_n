import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/local_db/location_db.dart';
import 'data/repository_impl/location_repository_impl.dart';
import 'domain/usecases/calculate_distance_usecase.dart';
import 'domain/usecases/generate_timelines_usecase.dart';
import 'presentation/controllers/location_tracking_controller.dart';
import 'presentation/screens/location_tracking_screen.dart';
import 'presentation/screens/admin_dashboard_screen.dart';
import 'presentation/screens/home_screen.dart';
import 'services/location_stream_service.dart';

void main() {
  runApp(const ProviderScope(child: EmployeeLocationApp()));
}

class EmployeeLocationApp extends ConsumerStatefulWidget {
  const EmployeeLocationApp({super.key});

  @override
  ConsumerState<EmployeeLocationApp> createState() =>
      _EmployeeLocationAppState();
}

class _EmployeeLocationAppState extends ConsumerState<EmployeeLocationApp> {
  late final LocationStreamService _streamService;

  @override
  void initState() {
    super.initState();
    _streamService = LocationStreamService();
  }

  @override
  void dispose() {
    _streamService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        locationTrackingControllerProvider.overrideWith((ref) {
          final db = LocationDb();
          final distanceUseCase = CalculateDistanceUseCase();
          final repo = LocationRepositoryImpl(
              db, distanceUseCase, GenerateTimelinesUseCase(distanceUseCase));
          final timelinesUseCase = GenerateTimelinesUseCase(distanceUseCase);

          const employeeId = 'demo-employee';

          // Start listening to native location stream and
          // persisting points into SQLite.
          _streamService.start(employeeId, repo);

          return LocationTrackingController(
            repo,
            timelinesUseCase,
            employeeId,
          );
        }),
        adminDashboardControllerProvider.overrideWith((ref) {
          final db = LocationDb();
          final distanceUseCase = CalculateDistanceUseCase();
          final repo = LocationRepositoryImpl(
              db, distanceUseCase, GenerateTimelinesUseCase(distanceUseCase));
          return AdminDashboardController(repo);
        }),
      ],
      child: MaterialApp(
        title: 'Employee Location Tracking',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.light,
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF1565C0), // Professional blue
            onPrimary: Colors.white,
            primaryContainer: Color(0xFFE3F2FD),
            onPrimaryContainer: Color(0xFF0D47A1),
            secondary: Color(0xFF42A5F5), // Light blue
            onSecondary: Colors.white,
            secondaryContainer: Color(0xFFBBDEFB),
            onSecondaryContainer: Color(0xFF1976D2),
            tertiary: Color(0xFF26A69A), // Teal for accents
            onTertiary: Colors.white,
            error: Color(0xFFD32F2F),
            onError: Colors.white,
            surface: Colors.white,
            onSurface: Color(0xFF1C1B1F),
            surfaceVariant: Color(0xFFE7E0EC),
            onSurfaceVariant: Color(0xFF49454F),
            outline: Color(0xFF79747E),
          ),
          appBarTheme: AppBarTheme(
            backgroundColor:
                const Color(0xFF1565C0), // Professional blue gradient start
            foregroundColor: Colors.white,
            elevation: 4,
            centerTitle: true,
            shadowColor: Colors.black26,
            titleTextStyle: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
            iconTheme: const IconThemeData(
              color: Colors.white,
              size: 24,
            ),
            actionsIconTheme: const IconThemeData(
              color: Colors.white,
              size: 24,
            ),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              elevation: 2,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          cardTheme: CardThemeData(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: const EdgeInsets.all(8),
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: const Color(0xFFF5F5F5),
          ),
          switchTheme: SwitchThemeData(
            thumbColor: MaterialStateProperty.resolveWith((states) {
              if (states.contains(MaterialState.selected)) {
                return const Color(0xFF42A5F5);
              }
              return Colors.grey;
            }),
            trackColor: MaterialStateProperty.resolveWith((states) {
              if (states.contains(MaterialState.selected)) {
                return const Color(0xFFBBDEFB);
              }
              return Colors.grey.withOpacity(0.5);
            }),
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: Color(0xFF1565C0),
            foregroundColor: Colors.white,
            elevation: 6,
          ),
          textTheme: const TextTheme(
            headlineLarge: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1C1B1F),
            ),
            headlineMedium: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1C1B1F),
            ),
            titleLarge: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1C1B1F),
            ),
            titleMedium: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Color(0xFF1C1B1F),
            ),
            bodyLarge: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.normal,
              color: Color(0xFF1C1B1F),
            ),
            bodyMedium: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.normal,
              color: Color(0xFF49454F),
            ),
          ),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF90CAF9),
            onPrimary: Color(0xFF0D47A1),
            primaryContainer: Color(0xFF1976D2),
            onPrimaryContainer: Color(0xFFE3F2FD),
            secondary: Color(0xFF64B5F6),
            onSecondary: Color(0xFF0D47A1),
            secondaryContainer: Color(0xFF1976D2),
            onSecondaryContainer: Color(0xFFBBDEFB),
            tertiary: Color(0xFF4DB6AC),
            onTertiary: Color(0xFF004D40),
            error: Color(0xFFEF5350),
            onError: Colors.white,
            surface: Color(0xFF1C1B1F),
            onSurface: Color(0xFFE6E1E5),
            surfaceVariant: Color(0xFF49454F),
            onSurfaceVariant: Color(0xFFCAC4D0),
            outline: Color(0xFF938F99),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF1C1B1F),
            foregroundColor: Color(0xFFE6E1E5),
            elevation: 2,
            centerTitle: true,
          ),
        ),
        themeMode: ThemeMode.system,
        home: const HomeScreen(),
      ),
    );
  }
}
