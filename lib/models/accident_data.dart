/// Model class representing accident/sensor data from the helmet.
///
/// Maps directly to the Supabase `accidents` table:
///   - id (int, primary key)
///   - accident (boolean)
///   - lat (float)
///   - lng (float)
///   - time (text)
///   - created_at (timestamp, default now())
class AccidentData {
  final int? id;
  final bool accident;
  final double latitude;
  final double longitude;
  final String time;
  final String helmetStatus;
  final DateTime? createdAt;

  AccidentData({
    this.id,
    required this.accident,
    required this.latitude,
    required this.longitude,
    required this.time,
    this.helmetStatus = 'Worn',
    this.createdAt,
  });

  /// Factory constructor to create AccidentData from a Supabase JSON row.
  factory AccidentData.fromJson(Map<String, dynamic> json) {
    return AccidentData(
      id: json['id'] as int?,
      accident: json['accident'] as bool? ?? false,
      latitude: (json['lat'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['lng'] as num?)?.toDouble() ?? 0.0,
      time: json['time'] as String? ?? '',
      helmetStatus: json['helmet_status'] as String? ?? 'Worn',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  /// Convert to JSON map — useful for inserting data into Supabase.
  Map<String, dynamic> toJson() {
    return {
      'accident': accident,
      'lat': latitude,
      'lng': longitude,
      'time': time,
    };
  }
}
