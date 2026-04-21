import 'package:intl/intl.dart';
import '../models/accident_data.dart';

/// Mock data service that simulates sensor data from the helmet.
///
/// ──────────────────────────────────────────────────────────
///  FUTURE SUPABASE INTEGRATION
/// ──────────────────────────────────────────────────────────
///  Replace this service with a SupabaseDataService that:
///   1. Initializes the Supabase client.
///   2. Listens to the `accidents` table in realtime:
///        supabase
///          .from('accidents')
///          .stream(primaryKey: ['id'])
///          .listen((data) { ... });
///   3. Returns AccidentData from the latest row.
/// ──────────────────────────────────────────────────────────

class MockDataService {
  // Fixed accident location coordinates
  static const double accidentLatitude = 19.045269371434717;
  static const double accidentLongitude = 72.84185970392818;

  // Internal state — toggle this to simulate an accident
  bool _accidentDetected = false;

  /// Returns the current helmet data.
  AccidentData getCurrentData() {
    final now = DateFormat('hh:mm:ss a, dd MMM yyyy').format(DateTime.now());

    return AccidentData(
      accident: _accidentDetected,
      latitude: accidentLatitude,
      longitude: accidentLongitude,
      time: now,
      helmetStatus: 'Worn',
    );
  }

  /// Trigger an accident (for internal use / testing).
  void triggerAccident() {
    _accidentDetected = true;
  }

  /// Reset accident state.
  void resetAccident() {
    _accidentDetected = false;
  }

  /// Whether an accident is currently active.
  bool get isAccidentActive => _accidentDetected;
}
