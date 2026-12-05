import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Stores the profile (id, name, photo) on the device: `localStorage` on web,
/// the app's preferences elsewhere.
class ProfileStore {
  static const _key = 'buckme.profile.v1';

  /// Stable identifier used as key for this profile's savings.
  static String newId() => 'p${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  Future<Profile?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return null;
      final data = jsonDecode(raw);
      if (data is! Map) return null;
      final name = (data['name'] as String? ?? '').trim();
      if (name.isEmpty) return null;
      final photo = data['photo'] as String?;
      var id = (data['id'] as String? ?? '').trim();
      final profile = Profile(
        id: id.isEmpty ? newId() : id,
        name: name,
        photoBytes: photo == null || photo.isEmpty ? null : base64Decode(photo),
      );
      // Profiles saved before the id existed get one now, keeping their money.
      if (id.isEmpty) await save(profile);
      return profile;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(Profile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'id': profile.id,
        'name': profile.name,
        'photo': profile.photoBytes == null ? null : base64Encode(profile.photoBytes!),
      }),
    );
  }
}

/// Photo bytes as loaded from the picker.
Uint8List asBytes(List<int> data) => Uint8List.fromList(data);
