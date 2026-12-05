import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../data/datasources/profile_store.dart';
import '../data/models/models.dart';

/// The signed-in owner: name and photo. `null` until the onboarding is done.
class ProfileController extends ChangeNotifier {
  ProfileController(this._store);

  final ProfileStore _store;

  Profile? profile;

  bool get isSignedIn => profile != null;

  String get name => profile?.name ?? '';

  Future<void> load() async {
    profile = await _store.load();
    notifyListeners();
  }

  Future<void> save(String name, Uint8List? photoBytes) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    // Same id when only name/photo change: the savings stay with this profile.
    final next = Profile(
      id: profile?.id ?? ProfileStore.newId(),
      name: clean,
      photoBytes: photoBytes,
    );
    profile = next;
    notifyListeners();
    await _store.save(next);
  }
}
