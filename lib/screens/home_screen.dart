import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/accident_data.dart';
import '../services/supabase_service.dart';
import '../services/alert_service.dart';
import '../widgets/status_card.dart';
import '../widgets/app_button.dart';
import 'alert_screen.dart';
import 'map_screen.dart';
import 'emergency_contacts_screen.dart';

/// Home / Dashboard Screen
///
/// Listens to Supabase realtime stream and triggers alerts
/// ONLY for NEW accidents (created after app start time).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  // ── Services ──
  final SupabaseService _supabaseService = SupabaseService();
  final AlertService _alertService = AlertService();

  // ── State ──
  AccidentData? _currentData;
  bool _isConnected = false;
  bool _hasActiveAlert = false; // only true when a NEW accident triggers
  String _lastUpdate = '--:--:-- --';
  int? _lastAlertedId; // prevents duplicate alerts for the same row

  // ── Fresh-data filtering ──
  // Flag 1: Skip the very first emission (always contains old data)
  bool _isInitialLoad = true;
  // Flag 2: Only accidents created AFTER this time trigger alerts
  late final DateTime _appStartTime;

  // ── Animation ──
  late AnimationController _pulseController;

  // ── Stream subscription ──
  StreamSubscription<List<Map<String, dynamic>>>? _streamSub;

  @override
  void initState() {
    super.initState();

    // Record app start time for fresh-data filtering
    _appStartTime = DateTime.now().toUtc();

    // Pulse animation for the status indicator
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    // Start listening to Supabase realtime
    _startListening();

    // ── DEBUG: Test if Supabase connection works ──
    _testConnection();
  }

  /// Debug helper — tests if we can read from Supabase at all.
  Future<void> _testConnection() async {
    try {
      debugPrint('🔍 Testing Supabase connection...');
      final data = await Supabase.instance.client
          .from('accidents')
          .select()
          .limit(1);
      debugPrint('✅ Supabase connection OK! Data: $data');
    } catch (e) {
      debugPrint('❌ Supabase connection FAILED: $e');
    }
  }

  @override
  void dispose() {
    _streamSub?.cancel();
    _alertService.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  // ──────────────────────────────────────────────────────────
  //  SUPABASE REALTIME LISTENER
  // ──────────────────────────────────────────────────────────
  void _startListening() {
    debugPrint('📡 Starting Supabase listener...');
    _streamSub = _supabaseService.getAccidentStream().listen(
      (List<Map<String, dynamic>> data) {
        if (!mounted) return;
        debugPrint('📥 Stream data received: ${data.length} rows');

        // Handle empty table gracefully
        if (data.isEmpty) {
          setState(() => _isConnected = true);
          return;
        }

        // ─── STEP 1: Skip the initial data load ───
        // Supabase .stream() ALWAYS sends all existing rows on
        // first connect. This is OLD data — we must ignore it.
        if (_isInitialLoad) {
          _isInitialLoad = false;
          debugPrint('⏭️ Skipped initial load (${data.length} old rows)');

          // Still update the UI with latest status (no alert)
          final latest = data.last;
          final accidentData = AccidentData.fromJson(latest);
          setState(() {
            _currentData = accidentData;
            _isConnected = true;
            _lastUpdate = DateFormat('hh:mm:ss a').format(DateTime.now());
          });
          return; // ← Do NOT check for accidents on initial load
        }

        // ─── STEP 2: Process new data ───
        final latest = data.last;
        final accidentData = AccidentData.fromJson(latest);

        setState(() {
          _currentData = accidentData;
          _isConnected = true;
          _lastUpdate = DateFormat('hh:mm:ss a').format(DateTime.now());
        });

        // ─── STEP 3: Check if this is a NEW accident ───
        _checkForNewAccident(accidentData);
      },
      onError: (error) {
        debugPrint('Supabase stream error: $error');
        if (mounted) {
          setState(() => _isConnected = false);
        }
      },
    );
  }

  /// Check if this accident is NEW and should trigger an alert.
  ///
  /// Three layers of protection:
  ///   1. isInitialLoad flag (handled above — skips first emission)
  ///   2. Timestamp check: createdAt must be AFTER appStartTime
  ///   3. Duplicate ID check: same row won't trigger twice
  void _checkForNewAccident(AccidentData data) {
    // Must be an actual accident
    if (!data.accident) return;

    // Must have a valid created_at timestamp
    if (data.createdAt == null) return;

    // Must be created AFTER the app started (timestamp filter)
    if (!data.createdAt!.isAfter(_appStartTime)) {
      debugPrint('⏭️ Ignored old accident (created before app start)');
      return;
    }

    // Must not be the same row we already alerted on (duplicate filter)
    if (data.id != null && data.id == _lastAlertedId) {
      debugPrint('⏭️ Ignored duplicate alert for id: ${data.id}');
      return;
    }

    // ✅ All checks passed → NEW accident → trigger alert!
    debugPrint('🚨 NEW accident detected! id: ${data.id}');
    _lastAlertedId = data.id;
    setState(() => _hasActiveAlert = true);
    _triggerAlert(data);
  }

  /// Trigger the full alert: sound + popup + navigation.
  void _triggerAlert(AccidentData data) {
    // Play alert sound
    _alertService.playAlertSound();

    // Show popup dialog
    _showAccidentDialog(data);
  }

  // ──────────────────────────────────────────────────────────
  //  ALERT DIALOG
  // ──────────────────────────────────────────────────────────
  void _showAccidentDialog(AccidentData data) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: const Color(0xFFFFF0F0),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.warning_amber,
                    color: Colors.red, size: 28),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  '🚨 ACCIDENT DETECTED!',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'An accident has been detected at:',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoRow(Icons.location_on,
                        'Lat: ${data.latitude.toStringAsFixed(6)}'),
                    const SizedBox(height: 6),
                    _infoRow(Icons.location_on,
                        'Lng: ${data.longitude.toStringAsFixed(6)}'),
                    const SizedBox(height: 6),
                    _infoRow(Icons.access_time, data.time),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Please check on the rider immediately!',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.red,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _alertService.stopAlertSound();
              },
              child: const Text('Dismiss'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _alertService.stopAlertSound();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AlertScreen(accidentData: data),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('View Details'),
            ),
          ],
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.red.shade300),
        const SizedBox(width: 8),
        Flexible(
          child: Text(text,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }

  // ──────────────────────────────────────────────────────────
  //  BUILD UI
  // ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    // Use _hasActiveAlert (not raw data) so old data doesn't show as active
    final bool isAccident = _hasActiveAlert;
    final String helmetStatus = _currentData?.helmetStatus ?? 'Waiting...';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6C63FF), Color(0xFF4ECDC4)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.shield,
                        color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Smart Helmet',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E),
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          'Guardian App',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Animated status indicator
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      final indicatorColor = isAccident
                          ? Colors.red
                          : (_isConnected
                              ? Color.lerp(
                                  const Color(0xFF00C853),
                                  const Color(0xFF69F0AE),
                                  _pulseController.value,
                                )!
                              : Colors.orange);
                      return Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: indicatorColor,
                          boxShadow: [
                            BoxShadow(
                              color: indicatorColor.withValues(
                                  alpha: 0.4 * _pulseController.value),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 8),
              Text(
                'Monitor your rider\'s safety in real-time',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
              ),

              const SizedBox(height: 24),

              // ── Status Cards ──
              StatusCard(
                title: 'HELMET STATUS',
                value: helmetStatus,
                icon: Icons.sports_motorsports,
                color: helmetStatus == 'Worn'
                    ? const Color(0xFF00C853)
                    : Colors.orange,
              ),
              const SizedBox(height: 12),
              StatusCard(
                title: 'SYSTEM STATUS',
                value: _isConnected ? 'Connected' : 'Connecting...',
                icon: _isConnected ? Icons.wifi : Icons.wifi_off,
                color: _isConnected
                    ? const Color(0xFF00C853)
                    : Colors.orange,
              ),
              const SizedBox(height: 12),
              StatusCard(
                title: 'ACCIDENT STATUS',
                value: isAccident ? 'Accident Detected!' : 'No Accident',
                icon: isAccident ? Icons.error : Icons.check_circle,
                color: isAccident ? Colors.red : const Color(0xFF00C853),
              ),

              const SizedBox(height: 20),

              // ── Last Update ──
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.update,
                        size: 18, color: Colors.grey.shade500),
                    const SizedBox(width: 10),
                    Text(
                      'Last updated: $_lastUpdate',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Location Preview ──
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF6C63FF).withValues(alpha: 0.06),
                      const Color(0xFF4ECDC4).withValues(alpha: 0.06),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        const Color(0xFF6C63FF).withValues(alpha: 0.15),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.location_on,
                            color: Color(0xFF6C63FF), size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Location Preview',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _locationChip(
                          'Lat',
                          _currentData?.latitude.toStringAsFixed(6) ??
                              'Waiting...',
                        ),
                        const SizedBox(width: 10),
                        _locationChip(
                          'Lng',
                          _currentData?.longitude.toStringAsFixed(6) ??
                              'Waiting...',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Action Buttons ──
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'View Location',
                      icon: Icons.map,
                      color: const Color(0xFF6C63FF),
                      onPressed: () {
                        // Use data coords if available, else default accident location
                        final lat = _currentData?.latitude ?? 19.045269371434717;
                        final lng = _currentData?.longitude ?? 72.84185970392818;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MapScreen(
                              latitude: lat,
                              longitude: lng,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Contacts',
                      icon: Icons.contacts,
                      color: const Color(0xFF4ECDC4),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const EmergencyContactsScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _locationChip(String label, String value) {
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A2E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
