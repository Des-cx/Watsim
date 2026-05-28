import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../cart_state.dart';
import '../order_state.dart';
import '../wallet_state.dart';
import '../notification_state.dart';
import '../main.dart';
import 'catalogue_screen.dart';
import 'wallet_screen.dart';
import 'deposit_screen.dart';
import '../services/language_service.dart';

// ─── BNPL Simulator Screen ─────────────────────────────────────────────────
class BnplSimulatorScreen extends StatefulWidget {
  final Product? product;
  final List<Product>? cartProducts; // when coming from cart
  const BnplSimulatorScreen({super.key, this.product, this.cartProducts});

  @override
  State<BnplSimulatorScreen> createState() => _BnplSimulatorScreenState();
}

class _BnplSimulatorScreenState extends State<BnplSimulatorScreen> {
  int? _selectedMonths; // null = not yet entered
  String? _paymentFrequency; // 'Daily', 'Weekly', 'Monthly'
  final TextEditingController _monthsController = TextEditingController();
  final FocusNode _monthsFocusNode = FocusNode();
  bool _isCalculating = false;

  @override
  void dispose() {
    _monthsController.dispose();
    _monthsFocusNode.dispose();
    super.dispose();
  }

  // Fee tiers based on duration
  int _feePercent(int months) {
    if (months == 1) return 0;
    if (months <= 3) return 2;
    if (months <= 6) return 5;
    if (months <= 12) return 8;
    if (months <= 24) return 12;
    return 15;
  }

  List<String> get _availableFrequencies {
    if (_selectedMonths == 1) return ['Daily', 'Weekly'];
    return ['Daily', 'Weekly', 'Monthly'];
  }

  Product get _product =>
      widget.cartProducts?.isNotEmpty == true
          ? widget.cartProducts!.first
          : widget.product ??
              const Product(
                name: 'Nike Air Max Supernova',
                price: '125,000 FCFA',
                monthlyPrice: '',
                icon: Icons.sports_outlined,
                category: 'Sport',
                cashback: 0,
                color: Color(0xFF2A0A0A),
                imageUrl:
                    'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=400&q=80',
                imageGradient: [Color(0xFF2A0A0A), Color(0xFF4A1515)],
              );

  int get _basePrice {
    // Parse the price string from the actual product (e.g. "249,000 FCFA" → 249000)
    final digits = _product.price.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 125000;
  }

  // Additional fees (based on product price percentage)
  int get _accountCreationFee => (_basePrice * 1) ~/ 100;
  int get _deliveryFee => (_basePrice * 2) ~/ 100;
  int get _pickUpFee => (_basePrice * 1) ~/ 100;
  int get _stockingFee => (_basePrice * 1) ~/ 100;

  int get _totalFees =>
      _accountCreationFee + _deliveryFee + _pickUpFee + _stockingFee;

  int get _total => _basePrice + _totalFees;
  int get _months => _selectedMonths ?? 1;
  int get _monthly => _total ~/ _months;

  int get _installmentCount {
    if (_paymentFrequency == 'Daily') return _months * 30;
    if (_paymentFrequency == 'Weekly') return _months * 4;
    return _months; // Monthly
  }

  int get _installmentAmount {
    if (_paymentFrequency == null) return _monthly;
    if (_paymentFrequency == 'Daily') return _total ~/ (_months * 30);
    if (_paymentFrequency == 'Weekly') return _total ~/ (_months * 4);
    return _monthly;
  }

  String _frequencyLabelLoc(LanguageService lang) {
    if (_paymentFrequency == 'Daily') return lang.perDay;
    if (_paymentFrequency == 'Weekly') return lang.perWeek;
    return lang.perMonthLabel;
  }

  String get _frequencyLabel {
    if (_paymentFrequency == 'Daily') return '/day';
    if (_paymentFrequency == 'Weekly') return '/week';
    return '/mo';
  }

  List<Map<String, String>> _installmentsLoc(LanguageService lang) {
    final now = DateTime.now();
    final count = _paymentFrequency == null ? _months : _installmentCount.clamp(1, 12);
    return List.generate(count, (i) {
      DateTime date;
      String instLabel;
      String dueLabel;
      if (_paymentFrequency == 'Daily') {
        date = now.add(Duration(days: i));
        instLabel = '${lang.dayLabel} ${i + 1}';
        dueLabel = i == 0 ? lang.immediate : '${lang.dueOn} ${date.day} ${_monthNameLoc(lang, date.month)}';
      } else if (_paymentFrequency == 'Weekly') {
        date = now.add(Duration(days: i * 7));
        instLabel = '${lang.weekLabel} ${i + 1}';
        dueLabel = i == 0 ? lang.immediate : '${lang.dueOn} ${date.day} ${_monthNameLoc(lang, date.month)}';
      } else {
        date = DateTime(now.year, now.month + i, 15);
        instLabel = '${lang.instalmentLabel} ${i + 1}';
        dueLabel = i == 0 ? lang.immediate : '${lang.dueOn} ${date.day} ${_monthNameLoc(lang, date.month)} ${date.year}';
      }
      return {'label': instLabel, 'due': dueLabel};
    });
  }

  List<Map<String, String>> get _installments {
    final now = DateTime.now();
    final count = _paymentFrequency == null ? _months : _installmentCount.clamp(1, 12);
    return List.generate(count, (i) {
      DateTime date;
      String instLabel;
      String dueLabel;
      if (_paymentFrequency == 'Daily') {
        date = now.add(Duration(days: i));
        instLabel = 'Day ${i + 1}';
        dueLabel = i == 0 ? 'Immediate' : 'Due on ${date.day} ${_monthName(date.month)}';
      } else if (_paymentFrequency == 'Weekly') {
        date = now.add(Duration(days: i * 7));
        instLabel = 'Week ${i + 1}';
        dueLabel = i == 0 ? 'Immediate' : 'Due on ${date.day} ${_monthName(date.month)}';
      } else {
        date = DateTime(now.year, now.month + i, 15);
        instLabel = 'Instalment ${i + 1}';
        dueLabel = i == 0 ? 'Immediate' : 'Due on ${date.day} ${_monthName(date.month)} ${date.year}';
      }
      return {'label': instLabel, 'due': dueLabel};
    });
  }

  String _monthNameLoc(LanguageService lang, int m) {
    final fr = ['Jan', 'Fév', 'Mar', 'Avr', 'Mai', 'Jun', 'Jul', 'Aoû', 'Sep', 'Oct', 'Nov', 'Déc'];
    final en = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return (lang.isFrench ? fr : en)[m - 1];
  }

  String _monthName(int m) => [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][m - 1];

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: SizedBox(
          width: 40,
          height: 40,
          child: Image(
            image: const AssetImage('assets/images/logo_green.png'),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Text('W',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800)),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined,
                color: AppColors.primaryGreen, size: 22),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WalletScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lang.simulateBnplTitle,
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text(lang.choosePlanBudget,
                style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
            const SizedBox(height: 20),

            // Product card
            AppCard(
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: _product.color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_product.icon,
                        color: Colors.white.withOpacity(0.6), size: 32),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_product.name,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                        const SizedBox(height: 4),
                        Text(_product.price,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryGreen)),
                      ],
                    ),
                  ),
                  const Icon(Icons.shopping_cart_outlined,
                      color: AppColors.textMuted, size: 22),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Duration input field
            Text(lang.financingDuration,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 1)),
            const SizedBox(height: 6),
            Text(
              'How long will it take you to finish contributing for this product?',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _monthsController,
              focusNode: _monthsFocusNode,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'e.g. 3',
                suffixText: 'months',
                suffixStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryGreen),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                      color: AppColors.primaryGreen, width: 2),
                ),
                filled: true,
                fillColor: AppColors.white,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 14),
              ),
              onChanged: (val) {
                final parsed = int.tryParse(val.trim()) ?? 0;
                if (parsed >= 1 && parsed <= 36) {
                  setState(() {
                    _isCalculating = true;
                    // Reset monthly freq if only 1 month
                    if (parsed == 1 && _paymentFrequency == 'Monthly') {
                      _paymentFrequency = null;
                    }
                  });
                  // Simulate calculation delay then reveal results
                  Future.delayed(const Duration(milliseconds: 900), () {
                    if (mounted) {
                      setState(() {
                        _selectedMonths = parsed;
                        _isCalculating = false;
                      });
                    }
                  });
                } else if (val.trim().isEmpty) {
                  setState(() {
                    _selectedMonths = null;
                    _isCalculating = false;
                  });
                }
              },
            ),
            const SizedBox(height: 16),

            // Payment amounts per frequency — only shown once months are entered
            if (_isCalculating) ...[
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Calculating your plan...',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ] else if (_selectedMonths != null) ...[
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Payment Amount Options',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Based on $_selectedMonths ${_selectedMonths == 1 ? 'month' : 'months'} contribution period',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    // Daily option (always shown)
                    _frequencyAmountTile(
                      icon: Icons.today_rounded,
                      label: lang.freqDaily,
                      sublabel: '${_selectedMonths! * 30} payments',
                      amount: _total ~/ (_selectedMonths! * 30),
                      suffix: '/day',
                    ),
                    const SizedBox(height: 10),
                    // Weekly option (always shown)
                    _frequencyAmountTile(
                      icon: Icons.date_range_rounded,
                      label: lang.freqWeekly,
                      sublabel: '${_selectedMonths! * 4} payments',
                      amount: _total ~/ (_selectedMonths! * 4),
                      suffix: '/week',
                    ),
                    // Monthly only if > 1 month
                    if (_selectedMonths! > 1) ...[
                      const SizedBox(height: 10),
                      _frequencyAmountTile(
                        icon: Icons.calendar_month_rounded,
                        label: lang.freqMonthly,
                        sublabel: '$_selectedMonths payments',
                        amount: _total ~/ _selectedMonths!,
                        suffix: '/month',
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Contribution details — only shown once months are entered
            if (_selectedMonths != null && !_isCalculating) ...[
              Text(lang.instalmentDetails,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                      letterSpacing: 1)),
              const SizedBox(height: 8),
            // Total cost breakdown
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Cost Breakdown',
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 12),
                  _row(lang.productPrice, _product.price),
                  const SizedBox(height: 6),
                  _row(
                    lang.accountCreationFee,
                    '+ ${_accountCreationFee ~/ 1000},${(_accountCreationFee % 1000).toString().padLeft(3, '0')} FCFA',
                    highlight: true,
                  ),
                  const SizedBox(height: 6),
                  _row(
                    lang.deliveryFeeLabel,
                    '+ ${_deliveryFee ~/ 1000},${(_deliveryFee % 1000).toString().padLeft(3, '0')} FCFA',
                    highlight: true,
                  ),
                  const SizedBox(height: 6),
                  _row(
                    lang.pickUpFee,
                    '+ ${_pickUpFee ~/ 1000},${(_pickUpFee % 1000).toString().padLeft(3, '0')} FCFA',
                    highlight: true,
                  ),
                  const SizedBox(height: 6),
                  _row(
                    lang.stockingFee,
                    '+ ${_stockingFee ~/ 1000},${(_stockingFee % 1000).toString().padLeft(3, '0')} FCFA',
                    highlight: true,
                  ),
                  const Divider(height: 20),
                  _row(
                    lang.totalAmount,
                    '${_total ~/ 1000},${(_total % 1000).toString().padLeft(3, '0')} FCFA',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: () => _goToConfirmPlan(context),
              child: Text(lang.confirmThisPlan),
            ),
            const SizedBox(height: 24),
            ], // end if (_selectedMonths != null && !_isCalculating)
          ],
        ),
      ),
    );
  }

  Widget _frequencyAmountTile({
    required IconData icon,
    required String label,
    required String sublabel,
    required int amount,
    required String suffix,
  }) {
    final fmtAmount = '${amount ~/ 1000},${(amount % 1000).toString().padLeft(3, '0')} FCFA';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.offWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFD0E8E5),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AppColors.primaryGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                Text(sublabel,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(fmtAmount,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryGreen)),
              Text(suffix,
                  style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(String l, String v, {bool highlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l,
            style: const TextStyle(
                fontSize: 14, color: AppColors.textSecondary)),
        Text(v,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: highlight
                    ? AppColors.primaryGreen
                    : AppColors.textPrimary)),
      ],
    );
  }

  void _goToConfirmPlan(BuildContext context) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ConfirmPlanScreen(
                  product: _product,
                  months: _months,
                  monthly: _monthly,
                  paymentFrequency: _paymentFrequency ?? 'Monthly',
                  accountCreationFee: _accountCreationFee,
                  deliveryFee: _deliveryFee,
                  pickUpFee: _pickUpFee,
                  stockingFee: _stockingFee,
                  basePrice: _basePrice,
                )));
  }
}

// ─── Confirm Plan Screen ───────────────────────────────────────────────────
class ConfirmPlanScreen extends StatefulWidget {
  final Product product;
  final int months;
  final int monthly;
  final String paymentFrequency;
  final int accountCreationFee;
  final int deliveryFee;
  final int pickUpFee;
  final int stockingFee;
  final int basePrice;

  const ConfirmPlanScreen({
    super.key,
    required this.product,
    required this.months,
    required this.monthly,
    required this.paymentFrequency,
    required this.accountCreationFee,
    required this.deliveryFee,
    required this.pickUpFee,
    required this.stockingFee,
    required this.basePrice,
  });

  @override
  State<ConfirmPlanScreen> createState() => _ConfirmPlanScreenState();
}

class _ConfirmPlanScreenState extends State<ConfirmPlanScreen> {
  Product get product => widget.product;
  int get months => widget.months;
  int get monthly => widget.monthly;
  String get paymentFrequency => widget.paymentFrequency;
  int get accountCreationFee => widget.accountCreationFee;
  int get deliveryFee => widget.deliveryFee;
  int get pickUpFee => widget.pickUpFee;
  int get stockingFee => widget.stockingFee;
  int get basePrice => widget.basePrice;
  int get totalFees => accountCreationFee + deliveryFee + pickUpFee + stockingFee;
  int get totalAmount => basePrice + totalFees;

  void _handleMakePayment(BuildContext context) {
    // Ask how much the user wants to contribute
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PaymentAmountSheet(
        totalAmount: totalAmount,
        onAmountConfirmed: (amount) {
          Navigator.pop(context);
          // Process payment directly without PIN
          final wallet = WalletState.instance;
          if (wallet.hasSufficientFunds(amount)) {
            wallet.deduct(amount);
            final orderNum =
                '#WTS-${DateTime.now().year}-${(DateTime.now().millisecondsSinceEpoch % 100000).toString().padLeft(5, '0')}';
            final order = ConfirmedOrder(
              product: product,
              months: months,
              monthly: monthly,
              paymentFrequency: paymentFrequency,
              fee: totalFees,
              basePrice: basePrice,
              confirmedAt: DateTime.now(),
              orderNumber: orderNum,
              initialAccumulatedFunds: amount,
              contributionAmounts: [amount],
            );
            int overpay = 0;
            if (amount >= totalAmount) {
              order.markFullyPaid();
              overpay = amount - totalAmount;
              if (overpay > 0) {
                wallet.refundOverpay(product.name, overpay);
              }
            } else {
              order.paidInstallments.add(0);
            }
            OrderState.instance.addOrder(order);
            CartState.instance.clear();
            NotificationState.instance.onBnplOrderConfirmed(
              product.name,
              monthly,
              months,
              paymentFrequency: paymentFrequency,
            );
            Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (_) => BnplPaymentStatusScreen(
                          order: order,
                          amountPaid: amount,
                          totalAmount: totalAmount,
                          overpayRefunded: overpay,
                        )));
          } else {
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              isScrollControlled: true,
              builder: (_) => _InsufficientFundsSheet(
                required: amount,
                available: wallet.balance,
              ),
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        // ── Centered large logo, NO "WATSIM" text ────────────────
        title: SizedBox(
          width: 52,
          height: 52,
          child: Image(
            image: const AssetImage('assets/images/logo_green.png'),
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Text('W',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
        centerTitle: true,
        // ── Wallet icon replaces profile avatar, and is functional ─
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined,
                color: AppColors.primaryGreen, size: 24),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WalletScreen()),
            ),
            tooltip: lang.totalBalance,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lang.confirmYourPlan,
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text(lang.reviewBeforeConfirm,
                style:
                    const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
            const SizedBox(height: 24),

            // Product summary
            AppCard(
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: product.color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(product.icon,
                        color: Colors.white.withOpacity(0.6), size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.name,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                        const SizedBox(height: 4),
                        Text(product.price,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryGreen)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Plan details card
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  _planRow(lang.durationLabel, () {
                    if (paymentFrequency == 'Daily') return '${months * 30} ${lang.daysLabel}';
                    if (paymentFrequency == 'Weekly') return '${months * 4} ${lang.weeksLabel}';
                    return '$months ${lang.monthsLabel}';
                  }()),
                  const Divider(height: 20),
                  _planRow(lang.paymentFrequencyLabel, paymentFrequency == 'Daily' ? lang.freqDaily : paymentFrequency == 'Weekly' ? lang.freqWeekly : lang.freqMonthly),
                  const Divider(height: 20),
                  _planRow(
                      lang.productPrice,
                      '${basePrice ~/ 1000},${(basePrice % 1000).toString().padLeft(3, '0')} FCFA'),
                  const Divider(height: 20),
                  _planRow(
                      lang.accountCreationFee,
                      '+ ${accountCreationFee ~/ 1000},${(accountCreationFee % 1000).toString().padLeft(3, '0')} FCFA',
                      highlight: true),
                  const Divider(height: 20),
                  _planRow(
                      lang.deliveryFeeLabel,
                      '+ ${deliveryFee ~/ 1000},${(deliveryFee % 1000).toString().padLeft(3, '0')} FCFA',
                      highlight: true),
                  const Divider(height: 20),
                  _planRow(
                      lang.pickUpFee,
                      '+ ${pickUpFee ~/ 1000},${(pickUpFee % 1000).toString().padLeft(3, '0')} FCFA',
                      highlight: true),
                  const Divider(height: 20),
                  _planRow(
                      lang.stockingFee,
                      '+ ${stockingFee ~/ 1000},${(stockingFee % 1000).toString().padLeft(3, '0')} FCFA',
                      highlight: true),
                  const Divider(height: 20),
                  _planRow(
                      lang.totalAmount,
                      '${totalAmount ~/ 1000},${(totalAmount % 1000).toString().padLeft(3, '0')} FCFA'),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ── Wallet balance preview ──────────────────────────────
            Builder(builder: (ctx) {
              final wallet = WalletState.instance;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primaryGreen.withOpacity(0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 18,
                          color: AppColors.primaryGreen,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${lang.walletBalance}: ${wallet.balanceFormatted}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () => _handleMakePayment(context),
                    child: Text(lang.makePayment),
                  ),
                ],
              );
            }),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppColors.primaryGreen),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(lang.editPlan,
                  style: const TextStyle(color: AppColors.primaryGreen)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _planRow(String label, String value, {bool highlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 14, color: AppColors.textSecondary)),
        Text(value,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: highlight
                    ? AppColors.primaryGreen
                    : AppColors.textPrimary)),
      ],
    );
  }
}

// ─── Order Success Screen ──────────────────────────────────────────────────
class OrderSuccessScreen extends StatelessWidget {
  final ConfirmedOrder order;
  const OrderSuccessScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    size: 64, color: AppColors.primaryGreen),
              ),
              const SizedBox(height: 28),
              Text(lang.orderConfirmed,
                  style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 10),
              Text(
                lang.orderConfirmedDesc,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    height: 1.5),
              ),
              const SizedBox(height: 40),
              AppCard(
                child: Column(
                  children: [
                    _detail(lang.orderNumberLabel, order.orderNumber),
                    const Divider(height: 16),
                    _detail('${order.paymentFrequency} ${lang.amountLabel}', order.monthlyFormatted),
                    const Divider(height: 16),
                    _detail(lang.frequencyLabel, order.paymentFrequency),
                    const Divider(height: 16),
                    _detail(lang.durationLabel, order.planDurationLabel),
                    const Divider(height: 16),
                    _detail(
                        lang.nextInstalment,
                        '${order.nextDue.day} ${_monthName(order.nextDue.month)} ${order.nextDue.year}'),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const MainShell()), (route) => false),
                child: Text(lang.backToHome),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MainShell(initialIndex: 3, initialHistoryTab: 1)),
                    (route) => false,
                  );
                },
                child: Text(lang.viewMyOrders),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detail(String l, String v) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary)),
        Text(v,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
      ],
    );
  }

  String _monthName(int m) => [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][m - 1];
}

// ─── Repayment Screen ──────────────────────────────────────────────────────
class RepaymentScreen extends StatelessWidget {
  const RepaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: WatsimAppBar(title: lang.repaymentTitle, showBack: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GradientCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lang.amountDueThisMonth,
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 8),
                  const Text('57,500 FCFA',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          color: AppColors.primaryGreen, size: 14),
                      const SizedBox(width: 6),
                      Text(lang.dueOnOctober25,
                          style: const TextStyle(
                              color: AppColors.primaryGreen,
                              fontSize: 13,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(lang.pendingInstalments,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 1)),
            const SizedBox(height: 12),
            _repayItem('Samsung S23', '${lang.instalmentLabel} 6/12', '15,000 FCFA',
                AppColors.warning, lang),
            const SizedBox(height: 10),
            _repayItem('MacBook Air M2', '${lang.instalmentLabel} 1/12', '45,000 FCFA',
                AppColors.primaryGreen, lang),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {},
              child: Text(lang.payAllInstalments),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppColors.primaryGreen),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(lang.partialPayment,
                  style: const TextStyle(color: AppColors.primaryGreen)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _repayItem(String name, String sub, String amount, Color color, LanguageService lang) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.receipt_long_rounded, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary)),
                Text(sub,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amount,
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: color)),
              Text(lang.toPay,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Payment Amount Entry Sheet ────────────────────────────────────────────
class _PaymentAmountSheet extends StatefulWidget {
  final int totalAmount;
  final void Function(int amount) onAmountConfirmed;

  const _PaymentAmountSheet({
    required this.totalAmount,
    required this.onAmountConfirmed,
  });

  @override
  State<_PaymentAmountSheet> createState() => _PaymentAmountSheetState();
}

class _PaymentAmountSheetState extends State<_PaymentAmountSheet> {
  final _controller = TextEditingController();
  String? _error;
  int _typedAmount = 0;

  String _fmt(int v) {
    final t = v ~/ 1000;
    final r = (v % 1000).toString().padLeft(3, '0');
    return '$t,$r FCFA';
  }

  void _confirm() {
    final raw = _controller.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(raw) ?? 0;
    if (amount <= 0) {
      setState(() => _error = 'Please enter a valid amount.');
      return;
    }
    final walletBalance = WalletState.instance.balance;
    if (amount > walletBalance) {
      setState(() => _error = 'Exceeds wallet balance: ${_fmt(walletBalance)}');
      return;
    }
    // Amounts above totalAmount are allowed — excess is refunded to wallet after order creation.
    widget.onAmountConfirmed(amount);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final int overpayPreview = _typedAmount > widget.totalAmount
        ? _typedAmount - widget.totalAmount
        : 0;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.payments_outlined, size: 28, color: AppColors.primaryGreen),
            ),
            const SizedBox(height: 14),
            Text(lang.enterFirstContribution,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            const Text(
              'Pay any amount you\'re comfortable with. It will accumulate towards your total.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            // Accumulated funds info banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primaryGreen.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.savings_outlined, size: 16, color: AppColors.primaryGreen),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Every payment accumulates. Transfer your balance to a new product anytime.',
                      style: const TextStyle(fontSize: 12, color: AppColors.primaryGreen),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Amount display if typed
            if (_typedAmount > 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.primaryGreen.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Text(lang.youAreContributing, style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    const SizedBox(height: 2),
                    Text(
                      _fmt(_typedAmount),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primaryGreen),
                    ),
                  ],
                ),
              ),
            // Overpay refund notice — shown when entered amount exceeds the total
            if (overpayPreview > 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.account_balance_wallet_outlined, size: 16, color: Colors.amber.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_fmt(overpayPreview)} above the total will be refunded to your wallet.',
                        style: TextStyle(fontSize: 12, color: Colors.amber.shade800, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Amount (FCFA)',
                hintText: 'e.g. 5,000',
                errorText: _error,
                prefixIcon: const Icon(Icons.attach_money_rounded, color: AppColors.primaryGreen),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primaryGreen, width: 2),
                ),
              ),
              onChanged: (val) {
                final raw = val.replaceAll(RegExp(r'[^0-9]'), '');
                setState(() {
                  _error = null;
                  _typedAmount = int.tryParse(raw) ?? 0;
                });
              },
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _confirm,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(lang.makePayment, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── PIN Confirm Sheet ─────────────────────────────────────────────────────
class _PinConfirmSheet extends StatefulWidget {
  final VoidCallback onPinConfirmed;
  const _PinConfirmSheet({required this.onPinConfirmed});

  @override
  State<_PinConfirmSheet> createState() => _PinConfirmSheetState();
}

class _PinConfirmSheetState extends State<_PinConfirmSheet> {
  String _pin = '';
  bool _error = false;
  bool _loading = false;

  void _addDigit(String d) {
    if (_pin.length >= 4 || _loading) return;
    setState(() { _pin += d; _error = false; });
    if (_pin.length == 4) _verify();
  }

  void _deleteDigit() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  void _verify() async {
    setState(() => _loading = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    // Accept any 4-digit PIN for demo
    setState(() => _loading = false);
    widget.onPinConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      decoration: const BoxDecoration(
        color: Color(0xFF0D1F1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.lock_outline_rounded, size: 28, color: AppColors.primaryGreen),
          ),
          const SizedBox(height: 14),
          Text(lang.enterPINToConfirm, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 6),
          Text(lang.confirmIdentityProceed, style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.55))),
          const SizedBox(height: 24),
          // PIN dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) => Container(
              margin: const EdgeInsets.symmetric(horizontal: 10),
              width: 16, height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < _pin.length
                    ? AppColors.primaryGreen
                    : Colors.white.withOpacity(0.15),
                border: Border.all(
                  color: _error ? Colors.redAccent : Colors.transparent,
                  width: _error ? 2 : 0,
                ),
              ),
            )),
          ),
          if (_error) ...[
            const SizedBox(height: 10),
            Text(lang.incorrectPINTryAgain, style: TextStyle(color: Colors.redAccent, fontSize: 13)),
          ],
          if (_loading) ...[
            const SizedBox(height: 16),
            const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryGreen)),
          ],
          const SizedBox(height: 24),
          // Numpad
          ...List.generate(3, (row) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(3, (col) {
                final digit = '${row * 3 + col + 1}';
                return _numKey(digit);
              }),
            ),
          )),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _numKey('', icon: Icons.fingerprint_rounded, color: Colors.white38),
              _numKey('0'),
              _numKey('', icon: Icons.backspace_outlined, onTap: _deleteDigit, color: Colors.white60),
            ],
          ),
        ],
      ),
    );
  }

  Widget _numKey(String digit, {IconData? icon, VoidCallback? onTap, Color? color}) {
    return GestureDetector(
      onTap: onTap ?? (digit.isEmpty ? null : () => _addDigit(digit)),
      child: Container(
        width: 72, height: 56,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(digit.isEmpty && icon == null ? 0 : 0.07),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: icon != null
              ? Icon(icon, color: color ?? Colors.white, size: 22)
              : Text(digit, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: color ?? Colors.white)),
        ),
      ),
    );
  }
}

// ─── BNPL Payment Status Screen ────────────────────────────────────────────
class BnplPaymentStatusScreen extends StatelessWidget {
  final ConfirmedOrder order;
  final int amountPaid;
  final int totalAmount;
  final int overpayRefunded;

  const BnplPaymentStatusScreen({
    super.key,
    required this.order,
    required this.amountPaid,
    required this.totalAmount,
    this.overpayRefunded = 0,
  });

  String _fmt(int v) => '${v ~/ 1000},${(v % 1000).toString().padLeft(3, '0')} FCFA';

  String _monthName(int m) => ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][m - 1];

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    // Use order.isFullyPaid (based on basePrice funds) rather than totalAmount
    // so that paying the full product price marks the order as complete even
    // if the service fee hasn't been separately covered.
    final isFullyPaid = order.isFullyPaid;
    final remaining = isFullyPaid
        ? 0
        : (order.basePrice - order.accumulatedFunds).clamp(0, order.basePrice);
    final progress = (order.accumulatedFunds / order.basePrice).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const MainShell()), (route) => false),
        ),
        title: Text(lang.bnplPaymentTitle, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Success banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isFullyPaid ? AppColors.primaryGreen : AppColors.primaryDark,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Container(
                    width: 64, height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isFullyPaid ? Icons.celebration_rounded : Icons.check_circle_outline_rounded,
                      size: 36, color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isFullyPaid ? lang.fullyPaid : lang.paymentSuccessful,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isFullyPaid ? lang.completedAllPayments : lang.instalmentRecorded,
                    style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.75)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Payment summary card
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lang.paymentSummary, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted, letterSpacing: 1)),
                  const SizedBox(height: 14),
                  _row(lang.orderLabel, order.orderNumber),
                  const Divider(height: 20),
                  _row(lang.productLabel, order.product.name),
                  const Divider(height: 20),
                  _row(lang.contributionAdded, _fmt(amountPaid), valueColor: AppColors.primaryGreen),
                  const Divider(height: 20),
                  _row(lang.accumulatedFunds, _fmt(order.accumulatedFunds), valueColor: AppColors.primaryGreen),
                  const Divider(height: 20),
                  _row(lang.remainingBalance, _fmt(remaining),
                      valueColor: remaining == 0 ? AppColors.primaryGreen : AppColors.warning),
                  const Divider(height: 20),
                  _row(lang.totalAmount, _fmt(totalAmount)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Progress bar card
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(lang.repaymentProgress, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      Text('${(progress * 100).round()}%', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primaryGreen)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 10,
                      backgroundColor: const Color(0xFFD0E8E5),
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryGreen),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${lang.paid2}: ${_fmt(amountPaid)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      Text('${lang.leftLabel}: ${_fmt(remaining)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: remaining == 0 ? AppColors.primaryGreen : AppColors.warning)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (!isFullyPaid) ...[
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(color: AppColors.warning.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.event_rounded, color: AppColors.warning, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(lang.nextPaymentDue, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                          const SizedBox(height: 2),
                          Text(
                            '${order.nextDue.day} ${_monthName(order.nextDue.month)} ${order.nextDue.year}',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
            if (overpayRefunded > 0) ...[
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(color: AppColors.primaryGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.primaryGreen, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(lang.overpaymentRefunded, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                          const SizedBox(height: 2),
                          Text(
                            '${_fmt(overpayRefunded)} ${lang.returnedToWallet}',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primaryGreen),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            ElevatedButton(
              onPressed: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const MainShell()), (route) => false),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                backgroundColor: AppColors.primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(lang.backToHome, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const MainShell(initialIndex: 3, initialHistoryTab: 1)),
                  (route) => false,
                );
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppColors.primaryGreen),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(lang.viewMyOrders, style: const TextStyle(color: AppColors.primaryGreen)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _row(String l, String v, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
        Text(v, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: valueColor ?? AppColors.textPrimary)),
      ],
    );
  }
}

// ─── Insufficient Funds Bottom Sheet ──────────────────────────────────────
class _InsufficientFundsSheet extends StatelessWidget {
  final int required;
  final int available;

  const _InsufficientFundsSheet({
    required this.required,
    required this.available,
  });

  String _fmt(int v) {
    final t = v ~/ 1000;
    final r = (v % 1000).toString().padLeft(3, '0');
    return '$t,$r FCFA';
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final shortfall = required - available;

    return Container(
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Icon
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E0),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.account_balance_wallet_outlined,
                size: 32, color: Color(0xFFF57C00)),
          ),
          const SizedBox(height: 16),

          Text(lang.insufficientBalance,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          Text(
            lang.insufficientBalanceDesc(_fmt(available), _fmt(required)),
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5),
          ),
          const SizedBox(height: 20),

          // Shortfall summary card
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8F0),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFCC80)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(lang.amountNeededTopUp,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary)),
                Text(_fmt(shortfall),
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFF57C00))),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Top Up button
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DepositScreen()),
              );
            },
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(lang.topUpWallet),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
              backgroundColor: AppColors.primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 10),

          // Cancel
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.maybeLater,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
