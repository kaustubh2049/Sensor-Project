import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Service for playing alert sounds when an accident is detected.
class AlertService {
  AudioPlayer? _audioPlayer;
  bool _isPlaying = false;

  /// Play the alert sound.
  /// Loads from assets/sounds/alert.mp3.
  Future<void> playAlertSound() async {
    if (_isPlaying) return; // prevent double-play

    try {
      _audioPlayer = AudioPlayer();
      await _audioPlayer!.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer!.play(AssetSource('sounds/alert.mp3'));
      _isPlaying = true;
    } catch (e) {
      // If audio file is missing or invalid, the app continues to work.
      debugPrint('Alert sound error: $e');
      _isPlaying = false;
    }
  }

  /// Stop the alert sound.
  Future<void> stopAlertSound() async {
    _isPlaying = false;
    try {
      await _audioPlayer?.stop();
      await _audioPlayer?.dispose();
      _audioPlayer = null;
    } catch (e) {
      debugPrint('Stop sound error: $e');
    }
  }

  /// Dispose the audio player.
  void dispose() {
    _isPlaying = false;
    _audioPlayer?.dispose();
    _audioPlayer = null;
  }
}
