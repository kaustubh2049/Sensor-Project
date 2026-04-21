import 'dart:convert';

/// Model class for an emergency contact.
class EmergencyContact {
  String name;
  String phone;
  String relationship;

  EmergencyContact({
    required this.name,
    required this.phone,
    required this.relationship,
  });

  /// Create from JSON map.
  factory EmergencyContact.fromJson(Map<String, dynamic> json) {
    return EmergencyContact(
      name: json['name'] as String,
      phone: json['phone'] as String,
      relationship: json['relationship'] as String,
    );
  }

  /// Convert to JSON map.
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'phone': phone,
      'relationship': relationship,
    };
  }

  /// Encode a list of contacts to a JSON string for storage.
  static String encodeList(List<EmergencyContact> contacts) {
    return jsonEncode(contacts.map((c) => c.toJson()).toList());
  }

  /// Decode a JSON string to a list of contacts.
  static List<EmergencyContact> decodeList(String jsonString) {
    final List<dynamic> parsed = jsonDecode(jsonString);
    return parsed.map((e) => EmergencyContact.fromJson(e)).toList();
  }
}
