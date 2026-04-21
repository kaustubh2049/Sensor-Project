import 'package:supabase_flutter/supabase_flutter.dart';

/// Service for interacting with Supabase backend.
///
/// ──────────────────────────────────────────────────────────
///  HOW IT WORKS
/// ──────────────────────────────────────────────────────────
///  1. The ESP32 (or manual insert) writes a row to the
///     `accidents` table in Supabase.
///  2. This service uses `.stream()` which listens to
///     Postgres changes in real time.
///  3. Every time a new row is inserted/updated, the stream
///     emits the full table data.
///  4. The HomeScreen picks up the latest row and checks
///     if it's a NEW accident (created after app start).
/// ──────────────────────────────────────────────────────────
class SupabaseService {
  /// Get the Supabase client singleton.
  SupabaseClient get _client => Supabase.instance.client;

  /// Returns a realtime stream of all rows in the `accidents` table.
  ///
  /// The stream emits `List<Map<String, dynamic>>` every time
  /// the table changes (insert, update, delete).
  Stream<List<Map<String, dynamic>>> getAccidentStream() {
    return _client
        .from('accidents')
        .stream(primaryKey: ['id']);
  }

  /// Fetch the latest accident row (useful for initial load).
  Future<Map<String, dynamic>?> getLatestAccident() async {
    final response = await _client
        .from('accidents')
        .select()
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return response;
  }
}
