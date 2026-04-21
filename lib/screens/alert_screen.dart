import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/accident_data.dart';
import '../widgets/app_button.dart';
import 'map_screen.dart';
import 'emergency_contacts_screen.dart';

class AlertScreen extends StatelessWidget {
  final AccidentData accidentData;
  const AlertScreen({super.key, required this.accidentData});

  Future<void> _sendEmergencySMS() async {
    final uri = Uri.parse(
      'sms:?body=EMERGENCY! Accident at ${accidentData.latitude}, ${accidentData.longitude} at ${accidentData.time}. Check on the rider!',
    );
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Emergency Alert',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Warning icon
            Container(
              width: 120, height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Colors.red.shade400, Colors.red.shade800]),
                boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.5), blurRadius: 30, spreadRadius: 5)],
              ),
              child: const Icon(Icons.warning_rounded, color: Colors.white, size: 60),
            ),
            const SizedBox(height: 24),
            const Text('ACCIDENT DETECTED',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.redAccent, letterSpacing: 1.2)),
            const SizedBox(height: 8),
            Text('Immediate attention required!', style: TextStyle(fontSize: 14, color: Colors.grey.shade400)),
            const SizedBox(height: 30),
            // Details card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.red.withOpacity(0.3), width: 1.5),
              ),
              child: Column(children: [
                _detailRow(Icons.access_time, 'Time', accidentData.time),
                Divider(color: Colors.white.withOpacity(0.08), height: 1),
                _detailRow(Icons.location_on, 'Latitude', accidentData.latitude.toStringAsFixed(6)),
                Divider(color: Colors.white.withOpacity(0.08), height: 1),
                _detailRow(Icons.location_on, 'Longitude', accidentData.longitude.toStringAsFixed(6)),
                Divider(color: Colors.white.withOpacity(0.08), height: 1),
                _detailRow(Icons.sports_motorsports, 'Helmet', accidentData.helmetStatus),
              ]),
            ),
            const SizedBox(height: 20),
            // Emergency message
            Container(
              width: double.infinity, padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline, color: Colors.redAccent, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  'The rider may have been in an accident. Contact them or emergency services immediately.',
                  style: TextStyle(fontSize: 13, color: Colors.red.shade200, height: 1.4),
                )),
              ]),
            ),
            const SizedBox(height: 30),
            // Buttons
            SizedBox(width: double.infinity, child: AppButton(
              label: 'Call Emergency Contact', icon: Icons.call, color: Colors.red,
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EmergencyContactsScreen())),
            )),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: AppButton(
                label: 'View on Map', icon: Icons.map, color: const Color(0xFF6C63FF),
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => MapScreen(latitude: accidentData.latitude, longitude: accidentData.longitude),
                )),
              )),
              const SizedBox(width: 12),
              Expanded(child: AppButton(
                label: 'Send Message', icon: Icons.message, color: const Color(0xFF4ECDC4),
                onPressed: _sendEmergencySMS,
              )),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.red.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: Colors.redAccent, size: 18),
        ),
        const SizedBox(width: 14),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.grey.shade500)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
        ]),
      ]),
    );
  }
}
