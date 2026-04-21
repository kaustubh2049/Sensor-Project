import 'package:shared_preferences/shared_preferences.dart';
import '../models/emergency_contact.dart';

/// Service for managing emergency contacts using shared_preferences.
class ContactService {
  static const String _storageKey = 'emergency_contacts';

  /// Load all saved contacts from local storage.
  Future<List<EmergencyContact>> loadContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_storageKey);

    if (data == null || data.isEmpty) {
      return [];
    }

    return EmergencyContact.decodeList(data);
  }

  /// Save the list of contacts to local storage.
  Future<void> saveContacts(List<EmergencyContact> contacts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, EmergencyContact.encodeList(contacts));
  }

  /// Add a new contact and save.
  Future<List<EmergencyContact>> addContact(
    List<EmergencyContact> currentList,
    EmergencyContact contact,
  ) async {
    currentList.add(contact);
    await saveContacts(currentList);
    return currentList;
  }

  /// Update a contact at a given index and save.
  Future<List<EmergencyContact>> updateContact(
    List<EmergencyContact> currentList,
    int index,
    EmergencyContact updatedContact,
  ) async {
    if (index >= 0 && index < currentList.length) {
      currentList[index] = updatedContact;
      await saveContacts(currentList);
    }
    return currentList;
  }

  /// Delete a contact at a given index and save.
  Future<List<EmergencyContact>> deleteContact(
    List<EmergencyContact> currentList,
    int index,
  ) async {
    if (index >= 0 && index < currentList.length) {
      currentList.removeAt(index);
      await saveContacts(currentList);
    }
    return currentList;
  }
}
