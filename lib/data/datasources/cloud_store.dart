import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// The account signed in on this phone, as the server describes it.
class CloudUser {
  const CloudUser({required this.email, required this.name});

  final String email;
  final String name;

  String get label => email.isNotEmpty ? email : (name.isNotEmpty ? name : 'il tuo account');
}

/// Everything this phone has stored for the app, ready to travel.
class CloudSnapshot {
  const CloudSnapshot({required this.keys, required this.updatedAt});

  final Map<String, String> keys;
  final int updatedAt;

  bool get isEmpty => keys.isEmpty;
}

class CloudSignInRequired implements Exception {
  const CloudSignInRequired();
}

class CloudFailure implements Exception {
  const CloudFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Talks to `/api/state` on the site: the same data the app keeps on the
/// device, saved under the signed-in account so another phone can get it.
class CloudStore {
  /// Preferences belonging to the app (profile, savings, goal…).
  static const _prefix = 'buckme.';

  /// Local bookkeeping, never uploaded.
  static const _syncedAt = 'buckme.sync.at';
  static const _dirty = 'buckme.sync.dirty';

  Uri get _state => Uri.base.resolve('/api/state');

  static const _jsonHeaders = {'accept': 'application/json', 'content-type': 'application/json'};

  /// Reads the account's data; `signedIn` is false when there is no session.
  Future<CloudResult> fetch() async {
    final response = await http.get(_state, headers: _jsonHeaders);
    if (response.statusCode == 401) return const CloudResult.signedOut();
    if (response.statusCode != 200) {
      throw CloudFailure('Il server ha risposto ${response.statusCode}');
    }
    final body = jsonDecode(response.body);
    if (body is! Map) throw const CloudFailure('Risposta del server non valida');
    final user = body['user'];
    final raw = body['state'];
    final keys = <String, String>{};
    if (raw is Map && raw['keys'] is Map) {
      (raw['keys'] as Map).forEach((key, value) {
        if (key is String && value is String) keys[key] = value;
      });
    }
    return CloudResult(
      signedIn: true,
      user: CloudUser(
        email: (user is Map ? user['email'] as String? : null) ?? '',
        name: (user is Map ? user['name'] as String? : null) ?? '',
      ),
      snapshot: CloudSnapshot(
        keys: keys,
        updatedAt: (body['updatedAt'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  /// Saves this phone's data under the account.
  Future<int> push() async {
    final state = await exportState();
    final response = await http.put(
      _state,
      headers: _jsonHeaders,
      body: jsonEncode({'state': {'keys': state, 'app': 'buckme', 'version': 1}}),
    );
    if (response.statusCode == 401) throw const CloudSignInRequired();
    if (response.statusCode != 200) {
      throw CloudFailure('Salvataggio non riuscito (${response.statusCode})');
    }
    final body = jsonDecode(response.body);
    final updatedAt = (body is Map ? (body['updatedAt'] as num?)?.toInt() : null) ?? 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_syncedAt, updatedAt);
    await prefs.setBool(_dirty, false);
    return updatedAt;
  }

  /// Everything the app stored on this phone, minus the sync bookkeeping.
  Future<Map<String, String>> exportState() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = <String, String>{};
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_prefix)) continue;
      if (key == _syncedAt || key == _dirty) continue;
      final value = prefs.getString(key);
      if (value != null) keys[key] = value;
    }
    return keys;
  }

  /// Replaces this phone's data with the account's copy.
  Future<void> importState(CloudSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    final local = prefs
        .getKeys()
        .where((key) => key.startsWith(_prefix) && key != _syncedAt && key != _dirty)
        .toList();
    for (final key in local) {
      if (!snapshot.keys.containsKey(key)) await prefs.remove(key);
    }
    for (final entry in snapshot.keys.entries) {
      await prefs.setString(entry.key, entry.value);
    }
    await prefs.setInt(_syncedAt, snapshot.updatedAt);
    await prefs.setBool(_dirty, false);
  }

  Future<bool> hasLocalProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('${_prefix}profile.v1');
    return raw != null && raw.isNotEmpty;
  }

  /// True when this phone has changes the account does not have yet.
  Future<bool> isDirty() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_dirty) ?? false;
  }

  Future<void> markDirty() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_dirty, true);
  }

  /// Sends the person to the sign-in page, coming back to the app afterwards.
  Future<void> openSignIn() async {
    final target = Uri.base.resolve('/auth/freebuff/signin?returnTo=%2F');
    await launchUrl(target, webOnlyWindowName: '_self');
  }

  /// Ends the session on the server, then reloads the app signed out.
  Future<void> signOut() async {
    try {
      await http.post(Uri.base.resolve('/auth/freebuff/signout'));
    } catch (_) {
      // Reload anyway: the app will show the signed-out state.
    }
    await launchUrl(Uri.base.replace(fragment: ''), webOnlyWindowName: '_self');
  }
}

/// Answer of `GET /api/state`.
class CloudResult {
  const CloudResult({required this.signedIn, this.user, this.snapshot});

  const CloudResult.signedOut() : signedIn = false, user = null, snapshot = null;

  final bool signedIn;
  final CloudUser? user;
  final CloudSnapshot? snapshot;
}
