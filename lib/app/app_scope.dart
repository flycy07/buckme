import 'package:flutter/widgets.dart';

import '../data/datasources/banking_data_source.dart';
import '../data/datasources/mock_data_sources.dart';
import '../data/datasources/profile_store.dart';
import '../data/datasources/savings_store.dart';
import '../data/repositories/repositories.dart';
import '../state/accounts_controller.dart';
import '../state/profile_controller.dart';

/// Composition root. This is the only place that decides which concrete data
/// sources are used: replace the mock sources with REST/Firebase/Supabase
/// implementations here and nothing else changes.
class AppDependencies {
  AppDependencies._({
    required this.accountRepository,
    required this.contentRepository,
    required this.profileStore,
    required this.savingsStore,
  }) {
    accounts = AccountsController(accountRepository);
    content = ContentController(contentRepository);
    profile = ProfileController(profileStore);
  }

  factory AppDependencies({
    BankingDataSource? banking,
    ContentDataSource? content,
    ProfileStore? profileStore,
    SavingsStore? savingsStore,
  }) {
    final savings = savingsStore ?? SavingsStore();
    return AppDependencies._(
      accountRepository: DefaultAccountRepository(
        banking ?? MockBankingDataSource(store: savings),
      ),
      contentRepository: DefaultContentRepository(content ?? MockContentDataSource()),
      profileStore: profileStore ?? ProfileStore(),
      savingsStore: savings,
    );
  }

  final AccountRepository accountRepository;
  final ContentRepository contentRepository;
  final ProfileStore profileStore;
  final SavingsStore savingsStore;
  late final AccountsController accounts;
  late final ContentController content;
  late final ProfileController profile;

  Future<void>? _ready;

  /// Loads the profile first, then the money saved under that profile.
  Future<void> get ready => _ready ??= _start();

  Future<void> _start() async {
    await profile.load();
    await Future.wait([
      accounts.load(profileId: profile.profile?.id ?? ''),
      content.load(),
    ]);
  }

  Future<void> warmUp() => ready;

  void dispose() {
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
