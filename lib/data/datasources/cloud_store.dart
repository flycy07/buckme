import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// The account signed in on this phone.
class CloudUser {
  const CloudUser({required this.email});

  final String email;

  String get label => email.isEmpty ? 'il tuo account' : email;
}

/// Everything this phone has stored for the app, ready to travel.
class CloudSnapshot {
  const CloudSnapshot({required this.keys, required this.updatedAt});

  final Map<String, String> keys;
  final int updatedAt;

  bool get isEmpty => keys.isEmpty;
}

/// Answer of the calls that just send something (code, receipt).
class SendResult {
  const SendResult.ok() : error = null;
  const SendResult.failure(this.error);

  final String? error;

  bool get ok => error == null;
}

/// What the server said after sign in / sign up / password recovery.
class AuthOutcome {
  const AuthOutcome({this.user, this.recoveryCode, this.error});

  const AuthOutcome.failure(String message) : user = null, recoveryCode = null, error = message;

  final CloudUser? user;

  /// Shown once, only after sign up or a password recovery.
  final String? recoveryCode;
  final String? error;

  bool get ok => error == null && user != null;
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

/// Talks to this site's account API: `/api/signup`, `/api/signin`,
/// `/api/recover`, `/api/signout` and `/api/state`. The session lives in an
/// HttpOnly cookie, so no token is ever kept in the browser storage.
class CloudStore {
  /// Preferences belonging to the app (profile, savings, goal…).
  static const _prefix = 'buckme.';

  /// Local bookkeeping, never uploaded.
  static const _syncedAt = 'buckme.sync.at';
  static const _dirty = 'buckme.sync.dirty';

  static const _jsonHeaders = {'accept': 'application/json', 'content-type': 'application/json'};

  Uri _endpoint(String path) => Uri.base.resolve(path);

  /// Reads the account's data; `signedIn` is false when there is no session.
  Future<CloudResult> fetch() async {
    final response = await http.get(_endpoint('/api/state'), headers: _jsonHeaders);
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
      user: CloudUser(email: (user is Map ? user['email'] as String? : null) ?? ''),
      snapshot: CloudSnapshot(
        keys: keys,
        updatedAt: (body['updatedAt'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  /// Sends a six-digit code to the address: entering it signs in (or creates
  /// the account the first time).
  Future<SendResult> requestCode(String email) async {
    final response = await http.post(
      _endpoint('/api/code'),
      headers: _jsonHeaders,
      body: jsonEncode({'email': email}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) return const SendResult.ok();
    return SendResult.failure(_errorOf(response));
  }

  /// Checks the code from the email and starts the session.
  Future<AuthOutcome> verifyCode(String email, String code) async {
    final response = await http.post(
      _endpoint('/api/code-verify'),
      headers: _jsonHeaders,
      body: jsonEncode({'email': email, 'code': code}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final payload = _payloadOf(response);
      return AuthOutcome(
        user: CloudUser(email: (payload?['user'] is Map ? payload!['user']['email'] as String? : null) ?? ''),
      );
    }
    return AuthOutcome.failure(_errorOf(response));
  }

  /// Sends the loan receipt (amount and link) to the borrower's address.
  Future<SendResult> sendLoanReceipt({
    required String to,
    required String person,
    required int amount,
    required String link,
    required String note,
  }) async {
    final response = await http.post(
      _endpoint('/api/loan-email'),
      headers: _jsonHeaders,
      body: jsonEncode({'to': to, 'person': person, 'amount': amount, 'link': link, 'note': note}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) return const SendResult.ok();
    if (response.statusCode == 401) {
      return const SendResult.failure('Per mandare la ricevuta devi prima accedere al tuo account');
    }
    return SendResult.failure(_errorOf(response));
  }

  Map? _payloadOf(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      return decoded is Map ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  String _errorOf(http.Response response) {
    final payload = _payloadOf(response);
    return payload?['error'] as String? ?? 'Qualcosa non ha funzionato (${response.statusCode})';
  }

  Future<AuthOutcome> signUp(String email, String password) =>
      _auth('/api/signup', {'email': email, 'password': password});

  Future<AuthOutcome> signIn(String email, String password) =>
      _auth('/api/signin', {'email': email, 'password': password});

  Future<AuthOutcome> recover(String email, String recoveryCode, String password) => _auth(
        '/api/recover',
        {'email': email, 'recoveryCode': recoveryCode, 'password': password},
      );

  Future<AuthOutcome> _auth(String path, Map<String, Object?> body) async {
    final response = await http.post(
      _endpoint(path),
      headers: _jsonHeaders,
      body: jsonEncode(body),
    );
    Map? payload;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) payload = decoded;
    } catch (_) {
      payload = null;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return AuthOutcome(
        user: CloudUser(email: (payload?['user'] is Map ? payload!['user']['email'] as String? : null) ?? ''),
        recoveryCode: payload?['recoveryCode'] as String?,
      );
    }
    final message = payload?['error'] as String? ?? 'Qualcosa non ha funzionato (${response.statusCode})';
    return AuthOutcome.failure(message);
  }

  Future<void> signOut() async {
    try {
      await http.post(_endpoint('/api/signout'), headers: _jsonHeaders);
    } catch (_) {
      // Offline: the local copy stays, the session will be cleared on the server.
    }
  }

  /// Saves this phone's data under the account.
  Future<int> push() async {
    final state = await exportState();
    final response = await http.put(
      _endpoint('/api/state'),
      headers: _jsonHeaders,
      body: jsonEncode({
        'state': {'keys': state, 'app': 'buckme', 'version': 1},
      }),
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
}

/// Answer of `GET /api/state`.
class CloudResult {
  const CloudResult({required this.signedIn, this.user, this.snapshot});

  const CloudResult.signedOut() : signedIn = false, user = null, snapshot = null;

  final bool signedIn;
  final CloudUser? user;
  final CloudSnapshot? snapshot;
}
