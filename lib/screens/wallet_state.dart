// ─── Global Wallet State ───────────────────────────────────────────────────
// Singleton holding balance + full transaction history.

enum TxType { deposit, withdrawal, bnpl, transfer }

class WalletTransaction {
  final TxType type;
  final String title;
  final int amount; // positive FCFA
  final bool isCredit;
  final DateTime date;
  final String tag;

  const WalletTransaction({
    required this.type,
    required this.title,
    required this.amount,
    required this.isCredit,
    required this.date,
    required this.tag,
  });

  String get amountFormatted {
    final thousands = amount ~/ 1000;
    final remainder = (amount % 1000).toString().padLeft(3, '0');
    return '$thousands,$remainder FCFA';
  }
}

class WalletState {
  WalletState._();
  static final WalletState instance = WalletState._();

  int _balance = 0; // starts at 0 so the empty-state is visible by default

  int get balance => _balance;

  String get balanceFormatted {
    final thousands = _balance ~/ 1000;
    final remainder = (_balance % 1000).toString().padLeft(3, '0');
    return '$thousands,$remainder FCFA';
  }

  // ── Transaction log ───────────────────────────────────────────────────────
  final List<WalletTransaction> _transactions = [];
  List<WalletTransaction> get transactions =>
      List.unmodifiable(_transactions.reversed.toList());

  void _addTx(WalletTransaction tx) {
    _transactions.add(tx);
    _notify();
  }

  // ── Mutations ─────────────────────────────────────────────────────────────
  bool hasSufficientFunds(int amount) => _balance >= amount;

  void topUp(int amount, {String operator = 'Mobile Money'}) {
    _balance += amount;
    _addTx(WalletTransaction(
      type: TxType.deposit,
      title: 'Deposit via $operator',
      amount: amount,
      isCredit: true,
      date: DateTime.now(),
      tag: 'SUCCESS',
    ));
  }

  void deduct(int amount, {String reason = 'Withdrawal', TxType type = TxType.withdrawal, String tag = 'PROCESSED'}) {
    if (_balance < amount) throw Exception('Insufficient funds');
    _balance -= amount;
    _addTx(WalletTransaction(
      type: type,
      title: reason,
      amount: amount,
      isCredit: false,
      date: DateTime.now(),
      tag: tag,
    ));
  }

  void addBnplPayment(String productName, int amount, int installment, int total) {
    _balance -= amount;
    _addTx(WalletTransaction(
      type: TxType.bnpl,
      title: 'BNPL — $productName',
      amount: amount,
      isCredit: false,
      date: DateTime.now(),
      tag: 'INSTALLMENT $installment/$total',
    ));
  }

  void addTransferReceived(String sender, int amount) {
    _balance += amount;
    _addTx(WalletTransaction(
      type: TxType.transfer,
      title: 'Transfer Received — $sender',
      amount: amount,
      isCredit: true,
      date: DateTime.now(),
      tag: 'SUCCESS',
    ));
  }

  // ── Listeners ─────────────────────────────────────────────────────────────
  final List<void Function()> _listeners = [];
  void addListener(void Function() l) => _listeners.add(l);
  void removeListener(void Function() l) => _listeners.remove(l);
  void _notify() {
    for (final l in _listeners) l();
  }
}
