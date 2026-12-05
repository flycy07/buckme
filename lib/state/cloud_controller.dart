import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/datasources/cloud_store.dart';

enum CloudStatus { unknown, signedOut, signedIn, error }

/// Keeps the account in sync: at start it brings down the data saved under the
/// account (or uploads what is only on this phone), then every change is sent
/// to the server, so changing device keeps the same money, loans and contacts.
class CloudController extends ChangeNotifier {
  CloudController(this._store, {required this.onRemoteApplied});

  final CloudStore _store;

  /// Reloads the app from the preferences after the account's data lands.
  final Future<void> Function() onRemoteApplied;

  CloudStatus status = CloudStatus.unknown;
  CloudUser? user;
  DateTime? lastSync;
  String? error;
  bool busy = false;

  bool _applyingRemote = false;
  Timer? _pushTimer;
  bool _disposed = false;

  bool get signedIn => status == CloudStatus.signedIn && user != null;

  /// True while data is being written from the server: local changes during
  /// this window are not ours and must not be uploaded.
  bool get isApplyingRemote => _applyingRemote;

  /// Called once at start, before the screens read the money.
  Future<void> start() async {
    busy = true;
    _notify();
    try {
      final result = await _store.fetch();
      if (!result.signedIn) {
        status = CloudStatus.signedOut;
        user = null;
        return;
      }
      user = result.user;
      await _syncWithAccount(result.snapshot);
      status = CloudStatus.signedIn;
    } catch (e) {
      error = _message(e);
      status = CloudStatus.error;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Creates the account and keeps this phone's data as its first copy.
  Future<AuthOutcome> signUp(String email, String password) async {
    busy = true;
    _notify();
    try {
      final outcome = await _store.signUp(email, password);
      if (!outcome.ok) return outcome;
      user = outcome.user;
      status = CloudStatus.signedIn;
      error = null;
      await _syncWithAccount(null);
      return outcome;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Signs in and brings down the data saved under the account.
  Future<AuthOutcome> signIn(String email, String password) async {
    busy = true;
    _notify();
    try {
      final outcome = await _store.signIn(email, password);
      if (!outcome.ok) return outcome;
      user = outcome.user;
      status = CloudStatus.signedIn;
      error = null;
      await _syncWithAccount(null);
      return outcome;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Sends the loan receipt to the borrower's email from the account.
  Future<SendResult> sendLoanReceipt({
    required String to,
    required String person,
    required int amount,
    required String link,
    required String note,
  }) =>
      _store.sendLoanReceipt(to: to, person: person, amount: amount, link: link, note: note);

  /// Asks the server to email a six-digit code to this address.
  Future<SendResult> requestCode(String email) => _store.requestCode(email);

  /// Signs in with the code that arrived by email (creates the account the
  /// first time) and brings down its data.
  Future<AuthOutcome> verifyCode(String email, String code) async {
    busy = true;
    _notify();
    try {
      final outcome = await _store.verifyCode(email, code);
      if (!outcome.ok) return outcome;
      user = outcome.user;
      status = CloudStatus.signedIn;
      error = null;
      await _syncWithAccount(null);
      return outcome;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// New password with the recovery code: the old one is replaced.
  Future<AuthOutcome> recover(String email, String recoveryCode, String password) async {
    busy = true;
    _notify();
    try {
      final outcome = await _store.recover(email, recoveryCode, password);
      if (!outcome.ok) return outcome;
      user = outcome.user;
      status = CloudStatus.signedIn;
      error = null;
      await _syncWithAccount(null);
      return outcome;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Saves the account's copy again (pull, when another phone wrote).
  Future<void> refreshFromAccount() async {
    if (!signedIn) return;
    busy = true;
    _notify();
    try {
      final result = await _store.fetch();
      if (!result.signedIn) {
        status = CloudStatus.signedOut;
        user = null;
        return;
      }
      user = result.user;
      await _syncWithAccount(result.snapshot);
      status = CloudStatus.signedIn;
      error = null;
    } catch (e) {
      error = _message(e);
    } finally {
      busy = false;
      _notify();
    }
  }

  /// What to do with the account's copy and this phone's copy.
  Future<void> _syncWithAccount(CloudSnapshot? snapshot) async {
    final remote = snapshot ?? (await _store.fetch().then((r) => r.snapshot));
    final localData = await _store.hasLocalProfile();
    final dirty = await _store.isDirty();

    if (remote == null || remote.isEmpty) {
      // Nothing saved yet: this phone becomes the account's data.
      if (localData) await _pushNow();
    } else if (dirty) {
      // This phone has changes the account has not seen: they win.
      await _pushNow();
    } else {
      await _applyRemote(remote);
    }
  }

  /// A local change happened: it goes to the account a moment later.
  void markDirty() {
    if (_applyingRemote) return;
    if (!signedIn) return;
    _pushTimer?.cancel();
    _pushTimer = Timer(const Duration(milliseconds: 1200), _pushNow);
  }

  Future<void> _pushNow() async {
    _pushTimer?.cancel();
    try {
      final updatedAt = await _store.push();
      lastSync = DateTime.fromMillisecondsSinceEpoch(updatedAt);
      error = null;
      if (status != CloudStatus.signedIn) status = CloudStatus.signedIn;
    } on CloudSignInRequired {
      status = CloudStatus.signedOut;
      user = null;
    } catch (e) {
      error = _message(e);
      await _store.markDirty();
    }
    _notify();
  }

  Future<void> _applyRemote(CloudSnapshot snapshot) async {
    _applyingRemote = true;
    try {
      await _store.importState(snapshot);
      await onRemoteApplied();
      lastSync = DateTime.fromMillisecondsSinceEpoch(snapshot.updatedAt);
    } finally {
      _applyingRemote = false;
    }
  }

  /// Ends the session: the money stays on this phone, the server copy remains.
  Future<void> signOut() async {
    await _store.signOut();
    status = CloudStatus.signedOut;
    user = null;
    error = null;
    _notify();
  }

  String _message(Object e) {
    if (e is CloudFailure) return e.message;
    return 'Nessuna connessione: appena torna, i dati si allineano';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _pushTimer?.cancel();
    super.dispose();
  }
}
