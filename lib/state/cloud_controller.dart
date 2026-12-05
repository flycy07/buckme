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
      final remote = result.snapshot;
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
      status = CloudStatus.signedIn;
    } catch (e) {
      error = _message(e);
      status = CloudStatus.error;
    } finally {
      busy = false;
      _notify();
    }
  }

  /// Saves the account's copy again (pull-to-refresh, or after signing in).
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
      final remote = result.snapshot;
      if (remote != null && !remote.isEmpty) await _applyRemote(remote);
      status = CloudStatus.signedIn;
      error = null;
    } catch (e) {
      error = _message(e);
    } finally {
      busy = false;
      _notify();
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

  Future<void> signIn() => _store.openSignIn();

  Future<void> signOut() async {
    await _store.signOut();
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
