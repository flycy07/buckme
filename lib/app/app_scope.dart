import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/datasources/banking_data_source.dart';
import '../data/datasources/cloud_store.dart';
import '../data/datasources/mock_data_sources.dart';
import '../data/datasources/profile_store.dart';
import '../data/datasources/savings_store.dart';
import '../data/repositories/repositories.dart';
import '../state/accounts_controller.dart';
import '../state/cloud_controller.dart';
import '../state/profile_controller.dart';
import '../services/notification_service.dart';
import '../services/notification_text.dart';

/// Composition root. This is the only place that decides which concrete data
/// sources are used: replace the mock sources with REST/Firebase/Supabase
/// implementations here and nothing else changes.
class AppDependencies {
  AppDependencies._({
    required this.accountRepository,
    required this.contentRepository,
    required this.profileStore,
    required this.savingsStore,
    CloudStore? cloudStore,
  }) {
    accounts = AccountsController(accountRepository);
    content = ContentController(contentRepository);
    profile = ProfileController(profileStore);
    cloud = CloudController(cloudStore ?? CloudStore(), onRemoteApplied: _reloadLocal);
    // Every change of profile or money is sent to the account (when signed in).
    accounts.addListener(_onAccountsChanged);
    profile.addListener(_onLocalChanged);
  }

  factory AppDependencies({
    BankingDataSource? banking,
    ContentDataSource? content,
    ProfileStore? profileStore,
    SavingsStore? savingsStore,
    CloudStore? cloudStore,
  }) {
    final savings = savingsStore ?? SavingsStore();
    return AppDependencies._(
      accountRepository: DefaultAccountRepository(
        banking ?? MockBankingDataSource(store: savings),
      ),
      contentRepository: DefaultContentRepository(content ?? MockContentDataSource()),
      profileStore: profileStore ?? ProfileStore(),
      savingsStore: savings,
      cloudStore: cloudStore,
    );
  }

  final AccountRepository accountRepository;
  final ContentRepository contentRepository;
  final ProfileStore profileStore;
  final SavingsStore savingsStore;
  late final AccountsController accounts;
  late final ContentController content;
  late final ProfileController profile;
  late final CloudController cloud;

  void _onLocalChanged() {
    if (cloud.isApplyingRemote) return;
    cloud.markDirty();
  }

  Timer? _notificationTimer;

  /// Money changed: keep the lock-screen notification in step with it.
  void _onAccountsChanged() {
    _onLocalChanged();
    _scheduleNotification();
  }

  /// One movement notifies several times in a row (loading, then ready): wait
  /// for the state to settle and draw the notification once.
  void _scheduleNotification() {
    _notificationTimer?.cancel();
    _notificationTimer = Timer(const Duration(seconds: 2), () {
      unawaited(_refreshNotification());
    });
  }

  /// Rewrites the notification with the balance and who is still waiting for
  /// the money back. Does nothing until the phone allowed notifications, and
  /// nothing at all when the text is the same as the one already shown.
  Future<void> _refreshNotification() async {
    if (!accounts.isReady) return;
    if (await notificationPermission() != 'granted') return;
    final text = balanceNotificationText(
      balance: accounts.balance,
      pending: accounts.pendingDebts,
      oweTotal: accounts.oweTotal,
    );
    await showBalanceNotification(title: text.title, body: text.body);
  }

  /// Rewrites the app state from the preferences (after the account's data
  /// replaced the local copy).
  Future<void> _reloadLocal() async {
    await profile.load();
    await accounts.load(profileId: profile.profile?.id ?? '');
  }

  Future<void>? _ready;

  /// Loads the profile first, then the money saved under that profile.
  Future<void> get ready => _ready ??= _start();

  Future<void> _start() async {
    // First the account: when the data lives on the server it lands here, then
    // the screens read it.
    await cloud.start();
    await profile.load();
    await Future.wait([
      accounts.load(profileId: profile.profile?.id ?? ''),
      content.load(),
    ]);
  }

  Future<void> warmUp() => ready;

  /// Deletes everything this phone saved under BuckMe and ends the session.
  Future<void> wipeLocal() async {
    try {
      await cloud.signOut();
    } catch (_) {
      // Offline: the local copy still goes.
    }
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((key) => key.startsWith('buckme.')).toList()) {
      await prefs.remove(key);
    }
    await profile.load();
    await accounts.load(profileId: '');
  }

  void dispose() {
    _notificationTimer?.cancel();
    accounts.removeListener(_onAccountsChanged);
    profile.removeListener(_onLocalChanged);
    cloud.dispose();
    accounts.dispose();
    content.dispose();
    profile.dispose();
  }
}

/// Exposes [AppDependencies] to the widget tree.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.dependencies, required super.child});

  final AppDependencies dependencies;

  static AppDependencies of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in context');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => dependencies != oldWidget.dependencies;
}
