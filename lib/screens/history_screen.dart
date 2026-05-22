import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../wallet_state.dart';
import '../notification_state.dart';
import '../order_state.dart';
import '../services/language_service.dart';
import 'deposit_screen.dart';
import 'catalogue_screen.dart';

class HistoryScreen extends StatefulWidget {
  final int initialTab;
  const HistoryScreen({super.key, this.initialTab = 0});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  String _filter = 'All';
  // Internal keys — display labels come from lang in build
  final _filterKeys = ['All', 'Deposits', 'Withdrawals', 'Transfers', 'BNPL'];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
    WalletState.instance.addListener(_onWalletChange);
    OrderState.instance.addListener(_onWalletChange);
    _seedDemoOrder();
  }

  void _seedDemoOrder() {
    if (OrderState.instance.orders.any((o) => o.orderNumber == '#WTS-DEMO-001')) return;
    final demoOrder = ConfirmedOrder(
      product: const Product(
        name: 'Samsung Galaxy S24',
        price: '450,000 FCFA',
        monthlyPrice: '150,000 FCFA',
        icon: Icons.smartphone_rounded,
        category: 'Electronics',
        cashback: 2,
        color: Color(0xFF1A237E),
        imageUrl: 'https://images.unsplash.com/photo-1610945265064-0e34e5519bbf?w=400&q=80',
        imageGradient: [Color(0xFF1A237E), Color(0xFF283593)],
      ),
      months: 3,
      monthly: 150000,
      fee: 22500,
      basePrice: 450000,
      confirmedAt: DateTime.now().subtract(const Duration(days: 95)),
      orderNumber: '#WTS-DEMO-001',
      paidInstallments: {0, 1, 2},
      isDemo: true,
    );
    OrderState.instance.addOrder(demoOrder);
  }

  @override
  void dispose() {
    WalletState.instance.removeListener(_onWalletChange);
    OrderState.instance.removeListener(_onWalletChange);
    _tabs.dispose();
    super.dispose();
  }

  void _onWalletChange() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final filterLabels = [lang.filterAll, lang.filterDeposits, lang.filterWithdrawals, lang.filterTransfers, lang.filterBNPL];
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        title: Text(lang.history),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded, color: Colors.white),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const StatisticsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.tune_rounded, color: Colors.white),
            onPressed: () => _showFilter(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: AppColors.primaryGreen,
          labelColor: AppColors.primaryGreen,
          unselectedLabelColor: Colors.white60,
          tabs: const [Tab(text: 'Transactions'), Tab(text: 'Orders'), Tab(text: 'Statistics')],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildTransactions(),
          _buildOrders(),
          const StatisticsScreen(embedded: true),
        ],
      ),
    );
  }

  List<WalletTransaction> get _filtered {
    final all = WalletState.instance.transactions;
    switch (_filter) {
      case 'Deposits':
        return all.where((t) => t.type == TxType.deposit).toList();
      case 'Withdrawals':
        return all.where((t) => t.type == TxType.withdrawal).toList();
      case 'Transfers':
        return all.where((t) => t.type == TxType.transfer).toList();
      case 'BNPL':
        return all.where((t) => t.type == TxType.bnpl).toList();
      default:
        return all;
    }
  }

  IconData _iconFor(WalletTransaction tx) {
    switch (tx.type) {
      case TxType.deposit:
        return Icons.arrow_circle_up_rounded;
      case TxType.withdrawal:
        return Icons.arrow_circle_down_rounded;
      case TxType.bnpl:
        return Icons.shopping_bag_rounded;
      case TxType.transfer:
        return Icons.people_alt_rounded;
    }
  }

  Color _colorFor(WalletTransaction tx) {
    switch (tx.type) {
      case TxType.deposit:
        return AppColors.primaryGreen;
      case TxType.withdrawal:
        return AppColors.warning;
      case TxType.bnpl:
        return AppColors.deepTeal;
      case TxType.transfer:
        return AppColors.secondaryGreen;
    }
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDay = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(txDay).inDays;
    if (diff == 0) {
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return 'Today, $h:$m';
    } else if (diff == 1) {
      return 'Yesterday';
    }
    const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month]} ${dt.day}, ${dt.year}';
  }

  Widget _buildTransactions() {
    final lang = LanguageProvider.of(context);
    final filterLabels = [lang.filterAll, lang.filterDeposits, lang.filterWithdrawals, lang.filterTransfers, lang.filterBNPL];
    final filtered = _filtered;
    final all = WalletState.instance.transactions;
    final hasAny = all.isNotEmpty;

    // Compute summary from real data
    int totalReceived = 0, totalSpent = 0;
    for (final t in all) {
      if (t.isCredit) {
        totalReceived += t.amount;
      } else {
        totalSpent += t.amount;
      }
    }
    final net = totalReceived - totalSpent;
    String _fmt(int v) {
      final thousands = v ~/ 1000;
      final rem = (v % 1000).toString().padLeft(3, '0');
      return '$thousands,$rem';
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: List.generate(_filterKeys.length, (idx) {
                final key = _filterKeys[idx];
                final label = filterLabels[idx];
                final sel = key == _filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _filter = key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primaryGreen : AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: sel
                                ? AppColors.primaryGreen
                                : const Color(0xFFD0E8E5)),
                      ),
                      child: Text(label,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: sel
                                  ? Colors.white
                                  : AppColors.textSecondary)),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (hasAny) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: _summaryChip('+${_fmt(totalReceived)}', 'Received', AppColors.primaryGreen),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _summaryChip('-${_fmt(totalSpent)}', 'Spent', AppColors.error),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _summaryChip(_fmt(net.abs()), 'Net', AppColors.deepTeal),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Expanded(
          child: filtered.isEmpty
              ? _buildEmptyState()
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, indent: 56),
                  itemBuilder: (_, i) {
                    final t = filtered[i];
                    final color = _colorFor(t);
                    return TransactionRow(
                      icon: _iconFor(t),
                      iconColor: color,
                      iconBg: color.withOpacity(0.1),
                      title: t.title,
                      subtitle: _formatDate(t.date),
                      amount: t.amountFormatted,
                      isCredit: t.isCredit,
                      tag: t.tag,
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ─── Orders Tab ────────────────────────────────────────────────────────────
  Widget _buildOrders() {
    final lang = LanguageProvider.of(context);
    final orders = OrderState.instance.orders;

    if (orders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.shopping_bag_outlined,
                    color: AppColors.primaryGreen, size: 38),
              ),
              const SizedBox(height: 18),
              Text(lang.noOrdersYet,
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 8),
              const Text(
                'Browse our catalogue and place your first\nBNPL order to see it here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13, color: AppColors.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const CatalogueScreen())),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  decoration: BoxDecoration(
                      color: AppColors.primaryGreen,
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(lang.browseCatalogue,
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _OrderCard(order: orders[i]),
    );
  }

  Widget _buildEmptyState() {
    final lang = LanguageProvider.of(context);
    final isFiltered = _filter != 'All';
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isFiltered ? Icons.filter_list_off_rounded : Icons.receipt_long_rounded,
                color: AppColors.primaryGreen,
                size: 34,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isFiltered ? 'No $_filter transactions yet' : 'No transactions yet',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? 'Try a different filter to see your history.'
                  : 'Make your first deposit to start\ntracking your transactions here.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary, height: 1.5),
            ),
            if (!isFiltered) ...[
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const DepositScreen())),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                  decoration: BoxDecoration(
                      color: AppColors.primaryGreen,
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(lang.makeDeposit,
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryChip(String amount, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text('$amount F',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  void _showFilter(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        final lang = LanguageProvider.of(ctx);
        return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lang.filterByPeriod,
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            ...['This Week', 'This Month', 'Last 3 Months', 'This Year']
                .map((p) => ListTile(
                      title: Text(p),
                      trailing: const Icon(Icons.chevron_right_rounded,
                          color: AppColors.textMuted),
                      onTap: () => Navigator.pop(context),
                    )),
          ],
        ),
        );
      }, // end filter period builder
    );
  }
}

// ─── Statistics Screen ─────────────────────────────────────────────────────
class StatisticsScreen extends StatefulWidget {
  final bool embedded;
  const StatisticsScreen({super.key, this.embedded = false});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  String _period = 'Month';
  final _periods = ['Week', 'Month', 'Quarter', 'Year'];

  @override
  void initState() {
    super.initState();
    WalletState.instance.addListener(_onWalletChange);
  }

  @override
  void dispose() {
    WalletState.instance.removeListener(_onWalletChange);
    super.dispose();
  }

  void _onWalletChange() => setState(() {});

  // Compute bar data from real transactions grouped by month
  List<_MonthBar> _computeBarData() {
    final txs = WalletState.instance.transactions;
    final Map<String, double> byMonth = {};
    const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    for (final t in txs) {
      if (!t.isCredit) {
        final key = months[t.date.month];
        byMonth[key] = (byMonth[key] ?? 0) + t.amount / 1000.0;
      }
    }
    return byMonth.entries
        .map((e) => _MonthBar(e.key, e.value))
        .toList()
      ..sort((a, b) {
        final order = months.indexOf(a.label).compareTo(months.indexOf(b.label));
        return order;
      });
  }

  List<_Cat> _computeCategories() {
    final txs = WalletState.instance.transactions.where((t) => !t.isCredit).toList();
    if (txs.isEmpty) return [];
    final total = txs.fold<int>(0, (s, t) => s + t.amount);
    final Map<TxType, int> byType = {};
    for (final t in txs) {
      byType[t.type] = (byType[t.type] ?? 0) + t.amount;
    }
    final labels = {
      TxType.bnpl: ('BNPL', AppColors.primaryGreen),
      TxType.withdrawal: ('Withdrawals', AppColors.secondaryGreen),
      TxType.transfer: ('Transfers', AppColors.deepTeal),
    };
    return byType.entries
        .where((e) => labels.containsKey(e.key))
        .map((e) {
          final info = labels[e.key]!;
          return _Cat(info.$1, e.value / total, info.$2);
        })
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final txs = WalletState.instance.transactions;
    final hasData = txs.isNotEmpty;

    final body = hasData ? _buildStats() : _buildEmptyState();

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: const WatsimAppBar(title: 'Statistics', showBack: true),
      body: body,
    );
  }

  Widget _buildEmptyState() {
    final lang = LanguageProvider.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.bar_chart_rounded,
                  color: AppColors.primaryGreen, size: 34),
            ),
            const SizedBox(height: 18),
            Text(lang.noDataYet,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            const Text(
              'Your spending statistics will appear\nhere once you make transactions.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13, color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const DepositScreen())),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    borderRadius: BorderRadius.circular(10)),
                child: Text(lang.makeDeposit,
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStats() {
    final lang = LanguageProvider.of(context);
    final txs = WalletState.instance.transactions;
    int totalReceived = 0, totalSpent = 0;
    for (final t in txs) {
      if (t.isCredit) {
        totalReceived += t.amount;
      } else {
        totalSpent += t.amount;
      }
    }

    String _fmt(int v) {
      final thousands = v ~/ 1000;
      final rem = (v % 1000).toString().padLeft(3, '0');
      return '+$thousands,$rem F';
    }

    String _fmtSpent(int v) {
      final thousands = v ~/ 1000;
      final rem = (v % 1000).toString().padLeft(3, '0');
      return '-$thousands,$rem F';
    }

    final barData = _computeBarData();
    final categories = _computeCategories();
    final maxBar = barData.isEmpty ? 1.0 : barData.map((b) => b.value).reduce((a, b) => a > b ? a : b);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8F2F1)),
            ),
            child: Row(
              children: _periods.map((p) {
                final sel = p == _period;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _period = p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primaryGreen : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Center(
                        child: Text(p,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: sel
                                    ? Colors.white
                                    : AppColors.textSecondary)),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                  child: _kpiCard('Income', _fmt(totalReceived),
                      AppColors.primaryGreen, Icons.trending_up_rounded)),
              const SizedBox(width: 12),
              Expanded(
                  child: _kpiCard('Expenses', _fmtSpent(totalSpent),
                      AppColors.error, Icons.trending_down_rounded)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _kpiCard('Transactions', '${txs.length}',
                      AppColors.deepTeal, Icons.receipt_long_rounded)),
              const SizedBox(width: 12),
              Expanded(
                  child: _kpiCard('Net Balance',
                      _fmt(totalReceived - totalSpent),
                      AppColors.secondaryGreen,
                      Icons.account_balance_wallet_rounded)),
            ],
          ),
          const SizedBox(height: 24),
          if (barData.isNotEmpty) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lang.spendingByMonth,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 140,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(barData.length, (i) {
                        final b = barData[i];
                        final h = (b.value / maxBar) * 130;
                        final isLast = i == barData.length - 1;
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              width: 28,
                              height: h.clamp(4.0, 130.0),
                              decoration: BoxDecoration(
                                color: isLast
                                    ? AppColors.primaryGreen
                                    : AppColors.primaryGreen.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(b.label,
                                style: TextStyle(
                                    fontSize: 10,
                                    color: isLast
                                        ? AppColors.primaryGreen
                                        : AppColors.textMuted,
                                    fontWeight: isLast
                                        ? FontWeight.w700
                                        : FontWeight.w400)),
                          ],
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
          if (categories.isNotEmpty) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lang.breakdownByCategory,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 16),
                  ...categories.map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: c.color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(c.name,
                                        style: const TextStyle(
                                            fontSize: 13,
                                            color: AppColors.textSecondary)),
                                  ],
                                ),
                                Text('${(c.value * 100).toInt()}%',
                                    style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: c.color)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            AppProgressBar(value: c.value, color: c.color),
                          ],
                        ),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }

  Widget _kpiCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textMuted)),
                Text(value,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Order Card Widget ─────────────────────────────────────────────────────
class _OrderCard extends StatefulWidget {
  final ConfirmedOrder order;
  const _OrderCard({required this.order});

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _withdrawn = false;
  bool _exchangeRequested = false;

  ConfirmedOrder get order => widget.order;

  String _monthName(int m) => [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
      ][m - 1];

  String _fmtDate(DateTime dt) =>
      '${dt.day} ${_monthName(dt.month)} ${dt.year}';

  String _fmt(int v) =>
      '${v ~/ 1000},${(v % 1000).toString().padLeft(3, '0')} FCFA';

  // ── Delivery Details sheet ─────────────────────────────────────────────
  void _showDeliveryDetails(BuildContext context) {
    final nameCtrl = TextEditingController(text: 'Jean-Paul Mbarga');
    final idCtrl = TextEditingController(text: 'CM-2024-0087432');
    final neighbourhoodCtrl = TextEditingController();
    final cityCtrl = TextEditingController();
    int quantity = 1;
    TimeOfDay? deliveryTime;
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final lang = LanguageProvider.of(ctx);
          return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD0D0D0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        width: 42, height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.local_shipping_outlined,
                            color: AppColors.primaryGreen, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Text(lang.deliveryDetails,
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Padding(
                    padding: EdgeInsets.only(left: 54),
                    child: Text('Confirm your identity and delivery info',
                        style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                  ),
                  const SizedBox(height: 22),
                  Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Full Name ──────────────────────────────
                        const _FieldLabel('FULL NAME'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: nameCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: _inputDeco(
                            label: 'Full name',
                            hint: 'e.g. Jean-Paul Mbarga',
                            icon: Icons.person_outline_rounded,
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),

                        // ── ID Card ────────────────────────────────
                        const _FieldLabel('ID CARD NUMBER'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: idCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: _inputDeco(
                            label: 'ID card number',
                            hint: 'e.g. CM-2024-0087432',
                            icon: Icons.credit_card_rounded,
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),

                        // ── Quantity ───────────────────────────────
                        const _FieldLabel('QUANTITY'),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.offWhite,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFD0E8E5)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(lang.numberOfItems,
                                  style: TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textSecondary)),
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      if (quantity > 1)
                                        setSheet(() => quantity--);
                                    },
                                    child: Container(
                                      width: 32, height: 32,
                                      decoration: BoxDecoration(
                                        color: quantity > 1
                                            ? AppColors.primaryGreen
                                                .withOpacity(0.1)
                                            : Colors.grey.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(Icons.remove_rounded,
                                          size: 16,
                                          color: quantity > 1
                                              ? AppColors.primaryGreen
                                              : AppColors.textMuted),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14),
                                    child: Text('$quantity',
                                        style: const TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary)),
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      if (quantity < 10)
                                        setSheet(() => quantity++);
                                    },
                                    child: Container(
                                      width: 32, height: 32,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryGreen
                                            .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(Icons.add_rounded,
                                          size: 16,
                                          color: AppColors.primaryGreen),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ── Neighbourhood ──────────────────────────
                        const _FieldLabel('NEIGHBOURHOOD'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: neighbourhoodCtrl,
                          decoration: _inputDeco(
                            label: 'Neighbourhood',
                            hint: 'e.g. Bastos, Nlongkak…',
                            icon: Icons.location_city_outlined,
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),

                        // ── City ───────────────────────────────────
                        const _FieldLabel('CITY'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: cityCtrl,
                          decoration: _inputDeco(
                            label: 'City',
                            hint: 'e.g. Yaoundé, Douala…',
                            icon: Icons.location_on_outlined,
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),

                        // ── Delivery time ──────────────────────────
                        const _FieldLabel('DELIVERY TIME'),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: deliveryTime ?? TimeOfDay.now(),
                              builder: (c, child) => Theme(
                                data: Theme.of(c).copyWith(
                                  colorScheme: const ColorScheme.light(
                                    primary: AppColors.primaryGreen,
                                    onPrimary: Colors.white,
                                    surface: Colors.white,
                                  ),
                                ),
                                child: child!,
                              ),
                            );
                            if (picked != null) setSheet(() => deliveryTime = picked);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 15),
                            decoration: BoxDecoration(
                              color: AppColors.offWhite,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: deliveryTime != null
                                      ? AppColors.primaryGreen
                                      : const Color(0xFFD0E8E5),
                                  width: deliveryTime != null ? 2 : 1),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.access_time_rounded,
                                    color: AppColors.primaryGreen, size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    deliveryTime != null
                                        ? 'Delivery at ${deliveryTime!.format(ctx)}'
                                        : 'Select delivery time',
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: deliveryTime != null
                                            ? AppColors.textPrimary
                                            : AppColors.textMuted),
                                  ),
                                ),
                                Icon(Icons.keyboard_arrow_down_rounded,
                                    color: deliveryTime != null
                                        ? AppColors.primaryGreen
                                        : AppColors.textMuted),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      if (deliveryTime == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please select a delivery time'),
                            backgroundColor: AppColors.warning,
                          ),
                        );
                        return;
                      }
                      // Close info sheet and open PIN confirmation
                      Navigator.pop(ctx);
                      _showDeliveryPinConfirm(
                        context,
                        fullName: nameCtrl.text.trim(),
                        idCard: idCtrl.text.trim(),
                        quantity: quantity,
                        city: cityCtrl.text.trim(),
                        neighbourhood: neighbourhoodCtrl.text.trim(),
                        deliveryTime: deliveryTime!,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      backgroundColor: AppColors.primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(lang.continueToPIN,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        );
        }, // end StatefulBuilder
      ),
    );
  }

  InputDecoration _inputDeco({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.primaryGreen, size: 20),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD0E8E5))),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD0E8E5))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryGreen, width: 2)),
      filled: true,
      fillColor: AppColors.offWhite,
    );
  }

  // ── Delivery PIN Confirmation sheet ────────────────────────────────────
  void _showDeliveryPinConfirm(
    BuildContext context, {
    required String fullName,
    required String idCard,
    required int quantity,
    required String city,
    required String neighbourhood,
    required TimeOfDay deliveryTime,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _DeliveryPinSheet(
        fullName: fullName,
        idCard: idCard,
        quantity: quantity,
        productName: order.product.name,
        orderNumber: order.orderNumber,
        onPinConfirmed: () {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Delivery confirmed for $fullName · $city, $neighbourhood at ${deliveryTime.format(context)}',
              ),
              backgroundColor: AppColors.primaryGreen,
            ),
          );
        },
      ),
    );
  }

  // ── Transfer to WatSim Wallet ────────────────────────────────────────────
  void _showTransfer(BuildContext context) {
    final accumulated = order.totalAmountPaid;
    final deduction   = (accumulated * 0.20).round();
    final netAmount   = accumulated - deduction;

    String fmt(int v) =>
        '${v ~/ 1000},${(v % 1000).toString().padLeft(3, '0')} FCFA';

    // Demo whitelist – numbers that have a verified WatSim account
    const verifiedNumbers = {
      '655000001', '655000002', '677000001',
      '699000001', '620000001', '690000001',
    };

    // 0 = phone entry  |  1 = PIN confirm  |  2 = success
    int step = 0;
    final phoneCtrl = TextEditingController();
    final pinCtrl   = TextEditingController();
    String? phoneError;
    String? pinError;
    bool unverified = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final lang = LanguageProvider.of(ctx);

          // ── drag handle ────────────────────────────────────────────────
          final handle = Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD0D0D0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );

          // ── funds breakdown card ───────────────────────────────────────
          final fundsCard = Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF607D8B).withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF607D8B).withOpacity(0.20)),
            ),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Accumulated funds',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted,
                        fontWeight: FontWeight.w600)),
                Text(fmt(accumulated),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                        color: Color(0xFF607D8B))),
              ]),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Service fee (20%)',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted,
                        fontWeight: FontWeight.w600)),
                Text('− ${fmt(deduction)}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                        color: Color(0xFFE53935))),
              ]),
              const Divider(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Recipient receives',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted,
                        fontWeight: FontWeight.w600)),
                Text(fmt(netAmount),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800,
                        color: AppColors.primaryGreen)),
              ]),
            ]),
          );

          // ═══════════════════════════════════════════════════════════════
          // STEP 0 – phone number entry
          // ═══════════════════════════════════════════════════════════════
          Widget buildPhoneStep() => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              handle,
              const SizedBox(height: 20),

              // Header row
              Row(children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF607D8B).withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.phone_android_rounded,
                      color: Color(0xFF607D8B), size: 22),
                ),
                const SizedBox(width: 14),
                const Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Transfer to WatSim Wallet',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary)),
                    SizedBox(height: 2),
                    Text('Send accumulated funds to another user',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                )),
              ]),
              const SizedBox(height: 18),

              fundsCard,
              const SizedBox(height: 18),

              // No funds yet
              if (accumulated == 0)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFFB74D)),
                  ),
                  child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.info_outline_rounded, color: Color(0xFFF57C00), size: 20),
                    SizedBox(width: 10),
                    Expanded(child: Text(
                      'No payments made yet. Make at least one instalment before transferring.',
                      style: TextStyle(fontSize: 13, color: Color(0xFFF57C00), height: 1.4),
                    )),
                  ]),
                )
              else ...[
                // Phone number input
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  maxLength: 15,
                  decoration: InputDecoration(
                    labelText: 'Recipient phone number',
                    hintText: 'e.g. 655000001',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    counterText: '',
                    errorText: phoneError,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (_) {
                    if (phoneError != null || unverified) {
                      setSheet(() { phoneError = null; unverified = false; });
                    }
                  },
                ),
                const SizedBox(height: 6),
                const Text(
                  'Demo verified numbers: 655000001 · 677000001 · 699000001',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted,
                      fontStyle: FontStyle.italic),
                ),

                // Unverified account warning
                if (unverified) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEF9A9A)),
                    ),
                    child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.warning_amber_rounded,
                          color: Color(0xFFE53935), size: 22),
                      SizedBox(width: 10),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('No WatSim Account Found',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700,
                                  color: Color(0xFFB71C1C))),
                          SizedBox(height: 4),
                          Text(
                            'This number does not have a verified WatSim account. '
                            'Check the number or ask the recipient to register on WatSim.',
                            style: TextStyle(fontSize: 12, color: Color(0xFFE53935),
                                height: 1.4),
                          ),
                        ],
                      )),
                    ]),
                  ),
                ],

                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: const Text('Continue'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF607D8B),
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      final phone = phoneCtrl.text
                          .trim()
                          .replaceAll(RegExp(r'[\s\-]'), '');
                      if (phone.isEmpty) {
                        setSheet(() => phoneError = 'Please enter a phone number.');
                        return;
                      }
                      if (phone.length < 8) {
                        setSheet(() => phoneError = 'Enter a valid phone number.');
                        return;
                      }
                      if (!verifiedNumbers.contains(phone)) {
                        setSheet(() { phoneError = null; unverified = true; });
                        return;
                      }
                      setSheet(() { unverified = false; phoneError = null; step = 1; });
                    },
                  ),
                ),
              ],
            ],
          );

          // ═══════════════════════════════════════════════════════════════
          // STEP 1 – PIN confirmation
          // ═══════════════════════════════════════════════════════════════
          Widget buildPinStep() => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              handle,
              const SizedBox(height: 20),

              Text(lang.confirmTransfer,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              Text(
                'Enter your 4-digit PIN to send ${fmt(netAmount)} '
                'to ${phoneCtrl.text.trim()}.',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary,
                    height: 1.4),
              ),
              const SizedBox(height: 20),

              // Transfer summary card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('From',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted,
                            fontWeight: FontWeight.w600)),
                    Text(order.product.name,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                  ]),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('To (WatSim)',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted,
                            fontWeight: FontWeight.w600)),
                    Text(phoneCtrl.text.trim(),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                  ]),
                  const Divider(height: 16),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Gross amount',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted,
                            fontWeight: FontWeight.w600)),
                    Text(fmt(accumulated),
                        style: const TextStyle(fontSize: 13,
                            fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                  ]),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Service fee (20%)',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted,
                            fontWeight: FontWeight.w600)),
                    Text('− ${fmt(deduction)}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                            color: Color(0xFFE53935))),
                  ]),
                  const Divider(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text('Recipient receives',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted,
                            fontWeight: FontWeight.w600)),
                    Text(fmt(netAmount),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800,
                            color: AppColors.primaryGreen)),
                  ]),
                ]),
              ),
              const SizedBox(height: 20),

              // PIN field
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                decoration: InputDecoration(
                  labelText: '4-digit PIN',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  counterText: '',
                  errorText: pinError,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onChanged: (_) {
                  if (pinError != null) setSheet(() => pinError = null);
                },
              ),
              const SizedBox(height: 6),
              Text(lang.demoPIN,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted,
                      fontStyle: FontStyle.italic)),
              const SizedBox(height: 20),

              Row(children: [
                Expanded(child: OutlinedButton(
                  onPressed: () => setSheet(() {
                    step = 0;
                    pinCtrl.clear();
                    pinError = null;
                  }),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    side: const BorderSide(color: AppColors.divider),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(lang.back,
                      style: const TextStyle(color: AppColors.textSecondary)),
                )),
                const SizedBox(width: 12),
                Expanded(child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 50),
                    backgroundColor: const Color(0xFF607D8B),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    if (pinCtrl.text != '1234') {
                      setSheet(() => pinError = 'Incorrect PIN. Please try again.');
                      return;
                    }
                    // Record outgoing transfer (deduct from wallet)
                    WalletState.instance.deduct(
                      accumulated,
                      reason: 'Transfer to ${phoneCtrl.text.trim()}',
                      type: TxType.transfer,
                      tag: 'SENT',
                    );
                    // Remove this order (funds have moved out)
                    OrderState.instance.removeOrder(order.orderNumber);
                    // Fire notification
                    NotificationState.instance.onProductTransferApplied(
                      fromProduct: order.product.name,
                      toProduct: phoneCtrl.text.trim(),
                      transferred: netAmount,
                      completed: false,
                    );
                    setSheet(() => step = 2);
                  },
                  child: Text(lang.confirmTransfer),
                )),
              ]),
            ],
          );

          // ═══════════════════════════════════════════════════════════════
          // STEP 2 – success screen
          // ═══════════════════════════════════════════════════════════════
          Widget buildSuccessStep() => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              handle,
              const SizedBox(height: 24),
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_circle_rounded,
                    size: 44, color: AppColors.primaryGreen),
              ),
              const SizedBox(height: 16),
              const Text('Transfer Successful!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 8),
              Text(
                '${fmt(netAmount)} has been sent to\n'
                '${phoneCtrl.text.trim()}\'s WatSim wallet.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: AppColors.textSecondary,
                    height: 1.5),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFB74D)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.info_outline_rounded,
                      color: Color(0xFFF57C00), size: 18),
                  const SizedBox(width: 10),
                  Flexible(child: Text(
                    '20% service fee of ${fmt(deduction)} was deducted '
                    'from your accumulated funds.',
                    style: const TextStyle(fontSize: 12, color: Color(0xFFF57C00),
                        height: 1.4),
                  )),
                ]),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(lang.done),
                ),
              ),
            ],
          );

          return Container(
            padding: EdgeInsets.fromLTRB(
                24, 20, 24, MediaQuery.of(ctx).viewInsets.bottom + 32),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: step == 0
                  ? buildPhoneStep()
                  : step == 1
                      ? buildPinStep()
                      : buildSuccessStep(),
            ),
          );
        },
      ),
    );
  }

  // ── Withdraw sheet ─────────────────────────────────────────────────────
  void _showWithdraw(BuildContext context) {
    final totalPaid = order.basePrice + order.fee;
    final chargeback = (totalPaid * 0.30).round();
    final refund = totalPaid - chargeback;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final lang = LanguageProvider.of(ctx);
        return Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: const Color(0xFFD0D0D0),
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.12),
                  shape: BoxShape.circle),
              child: const Icon(Icons.undo_rounded,
                  size: 28, color: AppColors.warning),
            ),
            const SizedBox(height: 14),
            Text(lang.withdrawPayment,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            const Text(
              'A 30% chargeback fee applies to all withdrawals.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.offWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFD0E8E5)),
              ),
              child: Column(
                children: [
                  _sheetRow('Total Paid', _fmt(totalPaid)),
                  const Divider(height: 16),
                  _sheetRow('30% Chargeback',
                      '− ${_fmt(chargeback)}',
                      valueColor: AppColors.warning),
                  const Divider(height: 16),
                  _sheetRow('You will receive',
                      _fmt(refund),
                      valueColor: AppColors.primaryGreen),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                WalletState.instance.topUp(refund);
                setState(() => _withdrawn = true);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${_fmt(refund)} refunded to your wallet.'),
                    backgroundColor: AppColors.primaryGreen,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                backgroundColor: AppColors.warning,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(lang.confirmWithdrawal,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppColors.primaryGreen),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(lang.cancel,
                  style: TextStyle(color: AppColors.primaryGreen)),
            ),
          ],
        ),
        );
      }, // end withdraw builder
    );
  }

  // ── Exchange sheet ─────────────────────────────────────────────────────
  void _showExchange(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final lang = LanguageProvider.of(ctx);
        return Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: const Color(0xFFD0D0D0),
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.deepTeal.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.swap_horiz_rounded,
                      color: AppColors.deepTeal, size: 22),
                ),
                const SizedBox(width: 12),
                Text(lang.exchangeProduct,
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
              ],
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.only(left: 54),
              child: Text(
                'Request a product exchange for your completed order. Our team will contact you within 24h.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.offWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD0E8E5)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                        color: order.product.color,
                        borderRadius: BorderRadius.circular(10)),
                    child: Icon(order.product.icon,
                        color: Colors.white.withOpacity(0.7), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.product.name,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                        Text(order.orderNumber,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  const Icon(Icons.swap_horiz_rounded,
                      color: AppColors.deepTeal, size: 22),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                setState(() => _exchangeRequested = true);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Exchange request submitted. We\'ll contact you within 24h.'),
                    backgroundColor: AppColors.deepTeal,
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                backgroundColor: AppColors.deepTeal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(lang.submitExchangeRequest,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                side: const BorderSide(color: AppColors.primaryGreen),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(lang.cancel,
                  style: TextStyle(color: AppColors.primaryGreen)),
            ),
          ],
        ),
        );
      }, // end exchange builder
    );
  }

  Widget _sheetRow(String l, String v, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        Text(v, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: valueColor ?? AppColors.textPrimary)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final isComplete = order.isFullyPaid;
    final paidCount = order.paidInstallments.length;
    final progress = paidCount / order.totalInstallments;

    final statusColor = isComplete ? AppColors.primaryGreen : AppColors.deepTeal;
    final statusLabel = isComplete ? 'Completed' : 'In Progress';
    final statusIcon = isComplete
        ? Icons.check_circle_rounded
        : Icons.timelapse_rounded;

    return Container(
      decoration: BoxDecoration(
        color: isComplete
            ? AppColors.primaryGreen.withOpacity(0.04)
            : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isComplete
              ? AppColors.primaryGreen.withOpacity(0.4)
              : const Color(0xFFD0E8E5),
          width: isComplete ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isComplete
                ? AppColors.primaryGreen.withOpacity(0.08)
                : AppColors.primaryDark.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ───────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: order.product.color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(order.product.icon,
                      color: Colors.white.withOpacity(0.7), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 2),
                      Text(order.orderNumber,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 12, color: statusColor),
                      const SizedBox(width: 4),
                      Text(statusLabel,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Body ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Progress bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(lang.instalmentsCount,
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                    Text('$paidCount / ${order.totalInstallments}',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: statusColor)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: statusColor.withOpacity(0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                  ),
                ),
                const SizedBox(height: 14),
                // Details row
                Row(
                  children: [
                    Expanded(
                      child: _detailChip(
                        Icons.calendar_today_rounded,
                        'Ordered',
                        _fmtDate(order.confirmedAt),
                        AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _detailChip(
                        isComplete
                            ? Icons.check_circle_outline_rounded
                            : Icons.schedule_rounded,
                        isComplete ? 'Completed' : 'Next due',
                        isComplete ? 'All paid ✓' : _fmtDate(order.nextDue),
                        statusColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _detailChip(
                        Icons.date_range_rounded,
                        'Plan',
                        order.planDurationLabel,
                        AppColors.deepTeal,
                      ),
                    ),
                  ],
                ),

                // ── Active order: Transfer + Withdraw buttons ────
                if (!isComplete) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _actionBtn(
                          icon: Icons.swap_horiz_rounded,
                          label: 'Transfer',
                          color: const Color(0xFF607D8B),
                          onTap: () => _showTransfer(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _actionBtn(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'Withdraw',
                          color: const Color(0xFFF57C00),
                          disabled: _withdrawn,
                          onTap: _withdrawn ? null : () => _showWithdraw(context),
                        ),
                      ),
                    ],
                  ),
                ],

                // ── Completed order: banner + 3 action buttons ────
                if (isComplete) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AppColors.primaryGreen.withOpacity(0.2)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.verified_rounded,
                            size: 14, color: AppColors.primaryGreen),
                        const SizedBox(width: 6),
                        Text(lang.allInstalmentsComplete,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryGreen)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _actionBtn(
                          icon: Icons.swap_horiz_rounded,
                          label: _exchangeRequested ? 'Requested' : 'Exchange',
                          color: const Color(0xFF607D8B),
                          disabled: _exchangeRequested,
                          onTap: _exchangeRequested
                              ? null
                              : () => _showExchange(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _actionBtn(
                          icon: Icons.undo_rounded,
                          label: _withdrawn ? 'Withdrawn' : 'Withdraw',
                          color: AppColors.warning,
                          disabled: _withdrawn,
                          onTap: _withdrawn
                              ? null
                              : () => _showWithdraw(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _actionBtn(
                          icon: Icons.local_shipping_outlined,
                          label: 'Delivery',
                          color: AppColors.primaryGreen,
                          onTap: () => _showDeliveryDetails(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onTap,
    bool disabled = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: disabled
              ? const Color(0xFFF0F0F0)
              : color.withOpacity(0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: disabled
                  ? const Color(0xFFDDDDDD)
                  : color.withOpacity(0.30)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 20,
                color: disabled ? AppColors.textMuted : color),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: disabled ? AppColors.textMuted : color)),
          ],
        ),
      ),
    );
  }

  Widget _detailChip(
      IconData icon, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 11, color: color),
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(
                      fontSize: 10,
                      color: color.withOpacity(0.8),
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 3),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

// ─── Field Label Helper ────────────────────────────────────────────────────
class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 0.8));
  }
}

// ─── Delivery PIN Sheet ────────────────────────────────────────────────────
class _DeliveryPinSheet extends StatefulWidget {
  final String fullName;
  final String idCard;
  final int quantity;
  final String productName;
  final String orderNumber;
  final VoidCallback onPinConfirmed;

  const _DeliveryPinSheet({
    required this.fullName,
    required this.idCard,
    required this.quantity,
    required this.productName,
    required this.orderNumber,
    required this.onPinConfirmed,
  });

  @override
  State<_DeliveryPinSheet> createState() => _DeliveryPinSheetState();
}

class _DeliveryPinSheetState extends State<_DeliveryPinSheet> {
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
    setState(() => _loading = false);
    widget.onPinConfirmed();
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
          24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 32),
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

          // Delivery summary
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.local_shipping_outlined,
                        color: AppColors.primaryGreen, size: 16),
                    SizedBox(width: 8),
                    Text('Confirm Delivery',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ],
                ),
                const SizedBox(height: 10),
                _infoRow(Icons.inventory_2_outlined, widget.productName,
                    badge: '×${widget.quantity}'),
                const SizedBox(height: 6),
                _infoRow(Icons.tag_rounded, widget.orderNumber),
                const SizedBox(height: 6),
                _infoRow(Icons.person_outline_rounded, widget.fullName),
                const SizedBox(height: 6),
                _infoRow(Icons.credit_card_rounded, widget.idCard),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(lang.enterPINToConfirm,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 6),
          Text('Authorise this delivery',
              style: TextStyle(
                  fontSize: 13, color: Colors.white.withOpacity(0.55))),
          const SizedBox(height: 20),

          // PIN dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              4,
              (i) => Container(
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
              ),
            ),
          ),
          if (_error) ...[
            const SizedBox(height: 10),
            Text(lang.incorrectPIN,
                style: TextStyle(color: Colors.redAccent, fontSize: 13)),
          ],
          if (_loading) ...[
            const SizedBox(height: 16),
            const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primaryGreen)),
          ],
          const SizedBox(height: 24),

          // Numpad
          ...List.generate(
            3,
            (row) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(3, (col) {
                  return _numKey('${row * 3 + col + 1}');
                }),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _numKey('', icon: Icons.fingerprint_rounded, color: Colors.white38),
              _numKey('0'),
              _numKey('',
                  icon: Icons.backspace_outlined,
                  onTap: _deleteDigit,
                  color: Colors.white60),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, {String? badge}) {
    return Row(
      children: [
        Icon(icon, size: 13, color: Colors.white54),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(fontSize: 12, color: Colors.white70),
              overflow: TextOverflow.ellipsis),
        ),
        if (badge != null)
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withOpacity(0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(badge,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryGreen)),
          ),
      ],
    );
  }

  Widget _numKey(String digit,
      {IconData? icon, VoidCallback? onTap, Color? color}) {
    return GestureDetector(
      onTap: onTap ?? (digit.isEmpty ? null : () => _addDigit(digit)),
      child: Container(
        width: 72, height: 56,
        decoration: BoxDecoration(
          color: Colors.white
              .withOpacity(digit.isEmpty && icon == null ? 0 : 0.07),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: icon != null
              ? Icon(icon, color: color ?? Colors.white, size: 22)
              : Text(digit,
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: color ?? Colors.white)),
        ),
      ),
    );
  }
}

class _Cat {
  final String name;
  final double value;
  final Color color;
  const _Cat(this.name, this.value, this.color);
}

class _MonthBar {
  final String label;
  final double value;
  const _MonthBar(this.label, this.value);
}
