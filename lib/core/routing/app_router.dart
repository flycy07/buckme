import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../data/models/models.dart';
import '../../presentation/current_account/current_account_screen.dart';
import '../../presentation/faq/faq_screen.dart';
import '../../presentation/family_account/family_account_screen.dart';
import '../../presentation/home/home_screen.dart';
import '../../presentation/pay/pay_amount_screen.dart';
import '../../presentation/pay/pay_screen.dart';
import '../../presentation/savings/loan_view_screen.dart';
import '../../presentation/savings/loans_screen.dart';
import '../../presentation/splash/splash_screen.dart';
import '../../presentation/transactions/transactions_screen.dart';
import '../../presentation/transfer/transfer_amount_screen.dart';
import '../../presentation/video/video_screen.dart';
import '../../presentation/welcome/welcome_screen.dart';
import '../utils/loan_link.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const welcome = '/welcome';
  static const home = '/home';
  static const savings = '/savings';
  static const loans = '/prestiti';
  static const loanView = '/prestito';
  static const currentAccount = '/current-account';
  static const transactions = '/transactions';
  static const transfer = '/transfer';
  static const faq = '/faq'; // argument: FaqItem
  static const video = '/video';
  static const pay = '/pay';
  static const payAmount = '/pay/amount'; // argument: Contact
}

/// Lets screens know when they become visible again (Home replays the mascot).
final RouteObserver<ModalRoute<void>> appRouteObserver = RouteObserver<ModalRoute<void>>();

abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    return switch (settings.name) {
      AppRoutes.splash => _fade(settings, const SplashScreen()),
      AppRoutes.welcome => _fade(settings, const WelcomeScreen()),
      AppRoutes.home => _fade(settings, const HomeScreen(), duration: 550),
      AppRoutes.savings => _push(settings, const SavingsScreen()),
      AppRoutes.loans => _push(settings, const LoansScreen()),
      AppRoutes.loanView => _push(
          settings,
          LoanViewScreen(loan: settings.arguments as SharedLoan?),
        ),
      AppRoutes.currentAccount => _push(settings, const CurrentAccountScreen()),
      AppRoutes.transactions => _push(settings, const TransactionsScreen()),
      AppRoutes.transfer => _push(settings, const TransferAmountScreen()),
      AppRoutes.faq => _push(settings, FaqScreen(item: settings.arguments! as FaqItem)),
      AppRoutes.video => _push(settings, const VideoScreen()),
      AppRoutes.pay => _push(settings, const PayScreen()),
      AppRoutes.payAmount =>
        _push(settings, PayAmountScreen(contact: settings.arguments! as Contact)),
      _ => _push(settings, const HomeScreen()),
    };
  }

  // Transition style between screens is not visible in the assets (docs/02
  // §B2): a native-feeling horizontal slide with swipe-back is used.
  static Route<T> _push<T>(RouteSettings settings, Widget page) =>
      CupertinoPageRoute<T>(settings: settings, builder: (_) => page);

  static Route<T> _fade<T>(RouteSettings settings, Widget page, {int duration = 300}) =>
      PageRouteBuilder<T>(
        settings: settings,
        transitionDuration: Duration(milliseconds: duration),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      );
}

/// For actions whose destination is not shown in the assets (docs/02 §A).
/// Release/profile builds stay silent so recordings look like the real app;
/// debug builds show a hint for the developer.
abstract final class UndefinedFlow {
  static void notify(BuildContext context, String action) {
    if (!kDebugMode) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('"$action": schermata non presente negli asset (docs/02)'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ));
  }
}
