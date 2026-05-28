// ─── Global Order State ─────────────────────────────────────────────────────
// In-memory singleton that stores confirmed BNPL orders.
import 'screens/catalogue_screen.dart';

class ConfirmedOrder {
  Product product;
  final int months;
  final int monthly;
  final int fee;
  int basePrice;
  final DateTime confirmedAt;
  final String orderNumber;

  /// Payment frequency chosen by the user: 'Daily', 'Weekly', or 'Monthly'.
  final String paymentFrequency;

  /// When true this order is a demo/seed entry and should NOT count
  /// toward the BNPL credit usage shown on the home/profile screens.
  final bool isDemo;

  /// True once the user has submitted a delivery request (after full contribution).
  bool deliveryRequested;

  /// True once the product has been physically delivered and confirmed.
  bool deliveryCompleted;

  /// Tracks which installment indices (0-based) have been paid.
  /// Index 0 is always paid at order confirmation (first instalment = immediate).
  final Set<int> paidInstallments;

  /// Running total of actual money the user has contributed to this order.
  /// Every call to [addContribution] adds to this value.
  /// This is the canonical "accumulated funds" used for transfers and display.
  int _accumulatedFunds;

  int get accumulatedFunds => _accumulatedFunds;

  /// Individual contribution amounts in order of payment.
  final List<int> contributionAmounts;

  ConfirmedOrder({
    required this.product,
    required this.months,
    required this.monthly,
    required this.fee,
    required this.basePrice,
    required this.confirmedAt,
    required this.orderNumber,
    this.paymentFrequency = 'Monthly',
    Set<int>? paidInstallments,
    this.isDemo = false,
    this.deliveryRequested = false,
    this.deliveryCompleted = false,
    int initialAccumulatedFunds = 0,
    List<int>? contributionAmounts,
  }) : paidInstallments = paidInstallments ?? {},
       _accumulatedFunds = initialAccumulatedFunds,
       contributionAmounts = contributionAmounts ?? [];

  /// Exchange this order's product for [newProduct] at [newPrice].
  ///
  /// Accumulated funds are transferred to the new product as-is.
  /// Installment slots are reset so progress is recalculated against the new price.
  /// Payment frequency is preserved — no new BNPL simulation needed.
  ///
  /// Returns a record describing the outcome:
  ///   - overpay : excess funds above newPrice (caller should refund to wallet)
  ///   - completed: whether the new product is immediately fully paid
  ({int overpay, bool completed}) exchangeProduct(Product newProduct, int newPrice) {
    product  = newProduct;
    basePrice = newPrice;

    // Reset installment slots — they will be re-credited from accumulated funds
    paidInstallments.clear();

    final int carried = _accumulatedFunds;
    int overpay  = 0;
    bool completed = false;

    if (carried >= newPrice) {
      // New product is already fully covered
      overpay   = carried - newPrice;
      completed = true;
      // Cap accumulated funds at newPrice (excess is refunded separately)
      _accumulatedFunds = newPrice;
      // Mark all installment slots as paid
      for (int i = 0; i < totalInstallments; i++) {
        paidInstallments.add(i);
      }
    } else {
      // Partially covered — mark as many slots as the carried funds allow
      int remaining = carried;
      for (int i = 0; i < totalInstallments; i++) {
        if (remaining >= perInstallment) {
          paidInstallments.add(i);
          remaining -= perInstallment;
        } else {
          break;
        }
      }
    }

    OrderState.instance._notify();
    return (overpay: overpay, completed: completed);
  }

  void markFullyPaid() {
    for (int i = 0; i < totalInstallments; i++) {
      paidInstallments.add(i);
    }
    OrderState.instance._notify();
  }

  /// Mark this order as having a delivery requested.
  void markDeliveryRequested() {
    deliveryRequested = true;
    OrderState.instance._notify();
  }

  /// Mark this order as delivered. The order stays in history but
  /// is no longer shown in the active order detail view.
  void markDeliveryCompleted() {
    deliveryRequested = true;
    deliveryCompleted = true;
    OrderState.instance._notify();
  }

  /// Add [amount] to accumulated funds and mark a payment slot.
  void addContribution(int amount) {
    _accumulatedFunds += amount;
    contributionAmounts.add(amount);
    // Mark the next unpaid installment slot so progress tracking still works
    for (int i = 0; i < totalInstallments; i++) {
      if (!paidInstallments.contains(i)) {
        paidInstallments.add(i);
        break;
      }
    }
    OrderState.instance._notify();
  }

  /// The actual amount paid per single instalment, accounting for frequency.
  /// `monthly` stores the month-based rate; for Daily/Weekly plans the real
  /// per-payment amount is smaller.
  int get perInstallment {
    if (paymentFrequency == 'Daily') return monthly ~/ 30;
    if (paymentFrequency == 'Weekly') return monthly ~/ 4;
    return monthly;
  }

  /// Total amount the user has actually paid so far.
  /// Uses [accumulatedFunds] which tracks real contributions.
  int get totalAmountPaid => _accumulatedFunds;

  // ── Frequency-aware helpers ──────────────────────────────────────────────

  /// Total number of payments based on frequency.
  /// Daily → months × 30, Weekly → months × 4, Monthly → months.
  int get totalInstallments {
    if (paymentFrequency == 'Daily') return months * 30;
    if (paymentFrequency == 'Weekly') return months * 4;
    return months;
  }

  /// Human-readable label for one payment period.
  String get frequencyPeriodLabel {
    if (paymentFrequency == 'Daily') return 'day';
    if (paymentFrequency == 'Weekly') return 'week';
    return 'month';
  }

  /// Suffix used in amount labels, e.g. "/day", "/week", "/month".
  String get frequencySuffix {
    if (paymentFrequency == 'Daily') return '/day';
    if (paymentFrequency == 'Weekly') return '/week';
    return '/month';
  }

  /// Human-readable plan duration label.
  /// Daily in 3 months → "90 days", Weekly → "12 weeks", Monthly → "3 months".
  String get planDurationLabel {
    if (paymentFrequency == 'Daily') return '${months * 30} days';
    if (paymentFrequency == 'Weekly') return '${months * 4} weeks';
    return '$months month${months > 1 ? 's' : ''}';
  }

  // ── Index tracking (always on totalInstallments scale) ──────────────────

  /// 0-based index of the current installment based on elapsed time.
  int get currentInstallmentIndex {
    final elapsedDays = DateTime.now().difference(confirmedAt).inDays;
    int elapsed;
    if (paymentFrequency == 'Daily') {
      elapsed = elapsedDays;
    } else if (paymentFrequency == 'Weekly') {
      elapsed = elapsedDays ~/ 7;
    } else {
      elapsed = elapsedDays ~/ 30;
    }
    return elapsed.clamp(0, totalInstallments - 1);
  }

  /// Whether the current installment has already been paid.
  bool get isCurrentInstallmentPaid =>
      paidInstallments.contains(currentInstallmentIndex);

  /// Whether all installments are paid.
  bool get isFullyPaid => paidInstallments.length >= totalInstallments;

  /// Number of installments remaining (unpaid).
  int get remainingPayments => totalInstallments - paidInstallments.length;

  /// Mark the current installment as paid.
  void payCurrentInstallment() {
    paidInstallments.add(currentInstallmentIndex);
    OrderState.instance._notify();
  }

  /// e.g. "Instalment 2/90" for daily, "2/12" weekly, "2/3" monthly.
  String get installmentLabel {
    final current = currentInstallmentIndex + 1;
    return 'Instalment $current/$totalInstallments';
  }

  /// Due date for a given installment index.
  DateTime installmentDueDate(int index) {
    if (paymentFrequency == 'Daily') {
      return confirmedAt.add(Duration(days: index + 1));
    } else if (paymentFrequency == 'Weekly') {
      return confirmedAt.add(Duration(days: (index + 1) * 7));
    }
    // Monthly: 15th of each subsequent month
    return DateTime(confirmedAt.year, confirmedAt.month + index, 15);
  }

  /// Due date for the current installment.
  DateTime get currentInstallmentDue => installmentDueDate(currentInstallmentIndex);

  /// Next unpaid installment due date.
  DateTime get nextDue {
    for (int i = 0; i < totalInstallments; i++) {
      if (!paidInstallments.contains(i)) {
        return installmentDueDate(i);
      }
    }
    return installmentDueDate(totalInstallments - 1);
  }

  String get monthlyFormatted {
    final k = monthly ~/ 1000;
    final r = (monthly % 1000).toString().padLeft(3, '0');
    return '$k,$r FCFA';
  }

  /// Same value as [monthlyFormatted] but with the frequency suffix appended.
  String get paymentAmountLabel => '${monthlyFormatted}${frequencySuffix}';

  /// Human-readable label for the next payment due date.
  /// e.g. "Next payment: 15 Jun" or "Next payment: Today"
  String get nextPaymentLabel {
    if (isFullyPaid) return 'All paid ✓';
    final due = nextDue;
    final today = DateTime.now();
    final isToday = due.year == today.year &&
        due.month == today.month &&
        due.day == today.day;
    if (isToday) return 'Next payment: Today';
    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return 'Next payment: ${due.day} ${monthNames[due.month - 1]}';
  }

  /// Human-readable label for the contribution end date.
  /// e.g. "Ends 15 Jun 2026" or "Completed ✓"
  String get contributionEndLabel {
    if (isFullyPaid) return 'Completed ✓';
    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final end = installmentDueDate(totalInstallments - 1);
    return 'Ends ${end.day} ${monthNames[end.month - 1]} ${end.year}';
  }
}

class OrderState {
  OrderState._();
  static final OrderState instance = OrderState._();

  final List<ConfirmedOrder> _orders = [];

  List<ConfirmedOrder> get orders => List.unmodifiable(_orders);

  void addOrder(ConfirmedOrder order) {
    _orders.insert(0, order); // newest first
    _notify();
  }

  /// Remove an order by its order number (used after a transfer).
  void removeOrder(String orderNumber) {
    _orders.removeWhere((o) => o.orderNumber == orderNumber);
    _notify();
  }

  /// Apply a transferred amount to [target] by adding it to the target's
  /// accumulated funds and marking installment slots as paid.
  ///
  /// Returns a record with:
  ///   - credited: number of installment slots newly marked paid
  ///   - overpay: any amount that exceeds the product remaining balance
  ///   - completed: whether the product is now fully paid off
  ({int credited, int overpay, bool completed}) applyTransferCredit(
      ConfirmedOrder target, int transferredAmount) {
    final alreadyPaid = target._accumulatedFunds;
    final totalNeeded = target.basePrice;
    final stillNeeded = (totalNeeded - alreadyPaid).clamp(0, totalNeeded);

    final int applied;
    final int overpay;
    if (transferredAmount > stillNeeded) {
      applied = stillNeeded;
      overpay = transferredAmount - stillNeeded;
    } else {
      applied = transferredAmount;
      overpay = 0;
    }

    target._accumulatedFunds += applied;

    int remaining = applied;
    int credited = 0;
    for (int i = 0; i < target.totalInstallments; i++) {
      if (!target.paidInstallments.contains(i) && remaining >= target.perInstallment) {
        target.paidInstallments.add(i);
        remaining -= target.perInstallment;
        credited++;
      }
    }

    // If overpay the product price is reached -> mark all slots paid
    if (overpay > 0) {
      for (int i = 0; i < target.totalInstallments; i++) {
        target.paidInstallments.add(i);
      }
    }

    final completed = target.isFullyPaid;
    _notify();
    return (credited: credited, overpay: overpay, completed: completed);
  }

  // Simple listener list
  final List<void Function()> _listeners = [];
  void addListener(void Function() l) => _listeners.add(l);
  void removeListener(void Function() l) => _listeners.remove(l);
  void _notify() {
    for (final l in _listeners) {
      l();
    }
  }
}
