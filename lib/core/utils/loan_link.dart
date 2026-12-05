import 'dart:convert';

import '../../data/models/models.dart';

/// Read-only snapshot of a loan, carried in the link the borrower opens.
class SharedLoan {
  const SharedLoan({
    required this.id,
    required this.person,
    required this.amount,
    required this.date,
    this.lender = '',
    this.note = '',
  });

  /// The lender's loan id: opening the same link twice records one debt only.
  final String id;

  /// Who received the money.
  final String person;

  /// Who lent the money (empty for links made before this field existed).
  final String lender;
  final int amount;
  final DateTime date;
  final String note;

  /// The debt this loan creates for the person opening the link.
  Debt toDebt() => Debt(
        id: id,
        person: lender.isEmpty ? person : lender,
        amount: amount,
        date: date,
        note: note,
      );
}

/// A loan link is `#/prestito?d=<token>`: no server, no account, the loan
/// travels inside the URL.
abstract final class LoanLink {
  static const route = '/prestito';

  static String tokenFor(Loan loan, {String lender = ''}) => _encode({
        'i': loan.id,
        'p': loan.person,
        'l': lender,
        'a': loan.amount,
        'd': _day(loan.date),
        'n': loan.note,
      });

  static String urlFor(Loan loan, {String lender = ''}) =>
      Uri.base.replace(fragment: '$route?d=${tokenFor(loan, lender: lender)}').toString();

  /// Token of the link this page was opened with (empty when there is none).
  static String get openedToken {
    final fragment = Uri.base.fragment;
    final index = fragment.indexOf('?');
    if (index == -1) return '';
    return Uri.splitQueryString(fragment.substring(index + 1))['d'] ?? '';
  }

  static SharedLoan? decode(String token) {
    if (token.isEmpty) return null;
    try {
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(token))));
      if (payload is! Map) return null;
      final person = (payload['p'] as String? ?? '').trim();
      final amount = (payload['a'] as num?)?.toInt() ?? 0;
      if (person.isEmpty || amount <= 0) return null;
      final id = (payload['i'] as String? ?? '').trim();
      return SharedLoan(
        // Links made before the id existed fall back to the token itself.
        id: id.isEmpty ? token : id,
        person: person,
        lender: (payload['l'] as String? ?? '').trim(),
        amount: amount,
        date: DateTime.tryParse(payload['d'] as String? ?? '') ?? DateTime.now(),
        note: (payload['n'] as String? ?? '').trim(),
      );
    } catch (_) {
      return null;
    }
  }

  static String _encode(Map<String, Object?> payload) =>
      base64Url.encode(utf8.encode(jsonEncode(payload)));

  static String _day(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
