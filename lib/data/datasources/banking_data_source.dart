import '../models/models.dart';

/// Raw access to banking data. Implementations: [MockBankingDataSource] today;
/// a REST / Firebase / Supabase source later, with the same contract.
abstract interface class BankingDataSource {
  /// Binds the following reads/writes to [profileId]: each profile keeps its
  /// own savings, movimenti and prestiti.
  Future<void> useProfile(String profileId);

  Future<CurrentAccount> fetchCurrentAccount();
  Future<SavingsAccount> fetchSavingsAccount();
  Future<List<FamilyMember>> fetchMembers();
  Future<List<Contact>> fetchContacts();

  /// Ledger of the savings account, newest first.
  Future<List<SavingsMove>> fetchSavingsMoves();

  /// Money lent out, newest first.
  Future<List<Loan>> fetchLoans();

  /// Money this profile has to give back, newest first.
  Future<List<Debt>> fetchDebts();

  /// Records a debt received through a shared link. Links can be opened more
  /// than once: the same [id] never creates a second debt.
  Future<void> receiveDebt({
    required String id,
    required String person,
    required int amount,
    required DateTime date,
    required String note,
  });

  /// Gives the money back: the savings shrink and the debt is closed.
  Future<void> settleDebt(String debtId);

  /// Pays [amount] from the current account to [contactId].
  Future<void> payContact(String contactId, int amount);

  /// Moves [amount] from the current account to the savings account.
  Future<void> transferToFamily(int amount);

  // --- Savings -------------------------------------------------------------

  /// Records money put aside: the balance grows.
  Future<void> depositToSavings(int amount);

  /// Records money spent back: the balance shrinks.
  Future<void> withdrawFromSavings(int amount);

  /// Lends [amount] to [person]: the balance shrinks and a loan is created.
  Future<void> lendTo({required String person, required int amount, required String note});

  /// Marks a loan as given back: the money returns to the savings balance.
  Future<void> returnLoan(String loanId);

  Future<void> updateGoal(int goal);
}

abstract interface class ContentDataSource {
  Future<List<FaqItem>> fetchFaqs();
}
