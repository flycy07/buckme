import '../core/utils/money_format.dart';
import '../data/models/models.dart';

/// Text of the lock-screen notification: the saved money, plus who is still
/// waiting for the money back.
({String title, String body}) balanceNotificationText({
  required int balance,
  required List<Debt> pending,
  required int oweTotal,
}) {
  final title = '💰 Saldo ${MoneyFormat.amount(balance)}';
  if (pending.isEmpty) {
    return (title: title, body: 'Nessun prestito da restituire. Buckati \'sti soldi!');
  }
  if (pending.length == 1) {
    final debt = pending.first;
    return (
      title: title,
      body: 'Restituisci ${MoneyFormat.amount(debt.amount)} a ${debt.person}.',
    );
  }
  return (
    title: title,
    body: 'Restituisci ${MoneyFormat.amount(oweTotal)} a ${pending.length} persone.',
  );
}
