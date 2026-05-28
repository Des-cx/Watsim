import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../notification_state.dart';
import '../order_state.dart';
import '../wallet_state.dart';
import 'deposit_screen.dart';
import 'catalogue_screen.dart';
import '../main.dart';
import 'balance_check_screen.dart';
import 'bnpl_simulator_screen.dart';
import 'wallet_screen.dart';
import 'order_detail_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import '../services/language_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _balanceVisible = true;
  bool _showAllPayments = false;
  int _notifCount = 0;
  int _slideshowIndex = 0;
  late final PageController _slideshowController;

  static const _slideshowItems = [
    _SlideshowItem(
      imageUrl: 'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=800&q=80',
      name: 'iPhone 15 Pro',
      price: '850,000 FCFA',
      monthly: 'from 141,700 FCFA/mo',
    ),
    _SlideshowItem(
      imageUrl: 'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=800&q=80',
      name: 'MacBook Pro M2',
      price: '1,200,000 FCFA',
      monthly: 'from 200,000 FCFA/mo',
    ),
    _SlideshowItem(
      imageUrl: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=800&q=80',
      name: 'Sony WH-1000XM5',
      price: '249,000 FCFA',
      monthly: 'from 41,500 FCFA/mo',
    ),
    _SlideshowItem(
      imageUrl: 'https://images.unsplash.com/photo-1593305841991-05c297ba4575?w=800&q=80',
      name: 'Samsung QLED 55"',
      price: '450,000 FCFA',
      monthly: 'from 75,000 FCFA/mo',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _slideshowController = PageController();
    _notifCount = NotificationState.instance.unreadCount;
    NotificationState.instance.addListener(_onNotifChanged);
    OrderState.instance.addListener(_onOrderChanged);
    WalletState.instance.addListener(_onOrderChanged);
    // Auto-advance slideshow every 3.5 seconds
    Future.delayed(Duration.zero, _startSlideshow);
  }

  void _startSlideshow() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 3500));
      if (!mounted) return false;
      final next = (_slideshowIndex + 1) % _slideshowItems.length;
      setState(() => _slideshowIndex = next);
      _slideshowController.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      return true;
    });
  }

  @override
  void dispose() {
    _slideshowController.dispose();
    NotificationState.instance.removeListener(_onNotifChanged);
    OrderState.instance.removeListener(_onOrderChanged);
    WalletState.instance.removeListener(_onOrderChanged);
    super.dispose();
  }

  void _onNotifChanged() {
    if (mounted) setState(() => _notifCount = NotificationState.instance.unreadCount);
  }

  void _onOrderChanged() {
    if (mounted) setState(() {});
  }

  List<Map<String, dynamic>> get _allPayments {
    return OrderState.instance.orders
        .where((o) => !o.isDemo)
        .map((o) => {
              'icon': o.product.icon,
              'title': o.product.name,
              'sub': o.contributionEndLabel,
              'amount': o.monthlyFormatted,
              'imageUrl': o.product.imageUrl,
              'order': o,
              'isPaid': o.isCurrentInstallmentPaid,
              'isFullyPaid': o.isFullyPaid,
            })
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final payments =
        _showAllPayments ? _allPayments : _allPayments.take(2).toList();

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        automaticallyImplyLeading: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: 14),
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryGreen.withOpacity(0.2),
              backgroundImage: const NetworkImage(
                'https://i.pravatar.cc/150?img=12',
              ),
            ),
          ),
        ),
        leadingWidth: 54,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(lang.helloUser,
                style: TextStyle(
                    color: AppColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600)),
            Text('@jeanbakari',
                style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    fontWeight: FontWeight.w400)),
          ],
        ),
        actions: [
          // ── Notification bell with badge ──────────────────────
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_outlined,
                    color: AppColors.white, size: 22),
                if (_notifCount > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryGreen,
                        shape: BoxShape.circle,
                      ),
                      constraints:
                          const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        _notifCount > 9 ? "9+" : "$_notifCount",
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
          ),
          // ── Wallet icon ───────────────────────────────────────
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined,
                color: AppColors.white, size: 22),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WalletScreen()),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Balance Card ──────────────────────────────────────────
            GradientCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(lang.availableBalance,
                          style: TextStyle(
                              color: Colors.white70, fontSize: 14)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(lang.verified,
                            style: TextStyle(
                                color: AppColors.primaryGreen,
                                fontSize: 11,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Flexible(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Text(
                            _balanceVisible ? WalletState.instance.balanceFormatted : '•••••• FCFA',
                            key: ValueKey(_balanceVisible),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // ── Eye icon: toggle balance visibility ──
                      GestureDetector(
                        onTap: () => setState(
                            () => _balanceVisible = !_balanceVisible),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            _balanceVisible
                                ? Icons.remove_red_eye_outlined
                                : Icons.visibility_off_outlined,
                            key: ValueKey(_balanceVisible),
                            color: Colors.white54,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // ── Credit Score row ─────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 36,
                          height: 36,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: 0.75,
                                strokeWidth: 4,
                                backgroundColor: Colors.white24,
                                valueColor: AlwaysStoppedAnimation(
                                    AppColors.primaryGreen),
                              ),
                              Text('75%',
                                  style: TextStyle(
                                      fontSize: 7,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(lang.creditScore,
                                  style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 11)),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Text('750',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(width: 6),
                                  Text(lang.excellent,
                                      style: const TextStyle(
                                          color: AppColors.primaryGreen,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.credit_score_rounded,
                            color: AppColors.primaryGreen, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // ── Deposit CTA ─────────────────────────────────
                  GestureDetector(
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const DepositScreen())),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 20),
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.18),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_circle_rounded,
                              color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            lang.deposit,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Buy Now Slideshow Banner ──────────────────────────────
            GestureDetector(
              onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const MainShell(initialIndex: 1))),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 180,
                  child: Stack(
                    children: [
                      // ── Page view of product slides ──
                      PageView.builder(
                        controller: _slideshowController,
                        itemCount: _slideshowItems.length,
                        onPageChanged: (i) => setState(() => _slideshowIndex = i),
                        itemBuilder: (ctx, i) {
                          final item = _slideshowItems[i];
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                item.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                    color: AppColors.primaryDark),
                              ),
                              // Dark gradient overlay
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerRight,
                                    end: Alignment.centerLeft,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withOpacity(0.75),
                                    ],
                                  ),
                                ),
                              ),
                              // Text overlay
                              Positioned(
                                left: 18,
                                bottom: 18,
                                right: 80,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(lang.buyNow,
                                        style: TextStyle(
                                            color: AppColors.primaryGreen,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.0)),
                                    const SizedBox(height: 4),
                                    Text(item.name,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 2),
                                    Text(item.price,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 2),
                                    Text(item.monthly,
                                        style: TextStyle(
                                            color: Colors.white.withOpacity(0.7),
                                            fontSize: 11)),
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                          color: AppColors.primaryGreen,
                                          borderRadius: BorderRadius.circular(7)),
                                      child: Text(lang.explore,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.5)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      // ── Dot indicators ──
                      Positioned(
                        bottom: 10,
                        right: 14,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(_slideshowItems.length, (i) {
                            final active = i == _slideshowIndex;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: active ? 18 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: active
                                    ? AppColors.primaryGreen
                                    : Colors.white38,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ── Upcoming Payments ─────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(lang.upcomingPayments,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                if (_allPayments.length > 2)
                  TextButton(
                    onPressed: () =>
                        setState(() => _showAllPayments = !_showAllPayments),
                    child: Text(
                      _showAllPayments ? lang.seeLess : lang.seeAll,
                      style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_allPayments.isEmpty)
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.receipt_long_outlined,
                            size: 36,
                            color: AppColors.primaryGreen.withOpacity(0.55)),
                      ),
                      const SizedBox(height: 16),
                      Text(lang.noUpcomingPayments,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 6),
                      Text(lang.ordersWillAppear,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textMuted)),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: () => Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const MainShell(initialIndex: 1))),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(lang.browseCatalogue,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: Column(
                    children: [
                      for (int i = 0; i < payments.length; i++) ...[
                        _installmentRow(
                          context,
                          lang,
                          payments[i]['icon'] as IconData,
                          payments[i]['title'] as String,
                          payments[i]['sub'] as String,
                          payments[i]['amount'] as String,
                          imageUrl: payments[i]['imageUrl'] as String?,
                          order: payments[i]['order'] as ConfirmedOrder?,
                          isPaid: payments[i]['isPaid'] as bool? ?? false,
                          isFullyPaid: payments[i]['isFullyPaid'] as bool? ?? false,
                        ),
                        if (i < payments.length - 1)
                          const Divider(height: 1),
                      ],
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 20),

            // ── Exclusive Offers ──────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(lang.exclusiveOffers,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                Icon(Icons.shopping_bag_outlined,
                    color: AppColors.textMuted, size: 20),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 210,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _productCard(
                    context,
                    'Hi-Fi Audio Pro',
                    '249,000 FCFA',
                    '15,000 ${lang.perMonth}',
                    color: const Color(0xFF1A2A2A),
                    imageUrl:
                        'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=300&q=80',
                    icon: Icons.headphones_rounded,
                    category: 'Electronics',
                  ),
                  const SizedBox(width: 12),
                  _productCard(
                    context,
                    'Classic Timepiece',
                    '85,000 FCFA',
                    '8,500 ${lang.perMonth}',
                    color: const Color(0xFF2A1A0A),
                    imageUrl:
                        'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=300&q=80',
                    icon: Icons.watch_rounded,
                    category: 'Accessories',
                  ),
                  const SizedBox(width: 12),
                  _productCard(
                    context,
                    'Samsung QLED 55\"',
                    '450,000 FCFA',
                    '75,000 ${lang.perMonth}',
                    color: const Color(0xFF0A1A2A),
                    imageUrl:
                        'https://images.unsplash.com/photo-1593305841991-05c297ba4575?w=300&q=80',
                    icon: Icons.tv_rounded,
                    category: 'Electronics',
                  ),
                  const SizedBox(width: 12),
                  _productCard(
                    context,
                    'iPhone 15 Pro',
                    '550,000 FCFA',
                    '55,000 ${lang.perMonth}',
                    color: const Color(0xFF1A1A2A),
                    imageUrl:
                        'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=300&q=80',
                    icon: Icons.phone_iphone_rounded,
                    category: 'Electronics',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _installmentRow(
    BuildContext context,
    LanguageService lang,
    IconData icon,
    String title,
    String sub,
    String amount, {
    String? imageUrl,
    ConfirmedOrder? order,
    bool isPaid = false,
    bool isFullyPaid = false,
  }) {
    Widget thumbnail;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      thumbnail = Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: AppColors.primaryGreen.withOpacity(0.1),
        ),
        clipBehavior: Clip.hardEdge,
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              Icon(icon, color: AppColors.secondaryGreen, size: 22),
          loadingBuilder: (_, child, progress) {
            if (progress == null) return child;
            return Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: AppColors.primaryGreen,
                  strokeWidth: 2,
                  value: progress.expectedTotalBytes != null
                      ? progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!
                      : null,
                ),
              ),
            );
          },
        ),
      );
    } else {
      thumbnail = Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.primaryGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: AppColors.secondaryGreen, size: 22),
      );
    }

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          thumbnail,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    overflow: TextOverflow.ellipsis,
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
          const SizedBox(width: 8),
          if (isFullyPaid)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                lang.paid,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryGreen),
              ),
            )
          else
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'ONGOING',
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFF57C00)),
              ),
            ),
          if (order != null) ...[
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 18),
          ],
        ],
      ),
    );

    if (order != null) {
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => OrderDetailScreen(order: order)),
        ),
        child: row,
      );
    }
    return row;
  }

  Widget _productCard(
    BuildContext context,
    String name,
    String price,
    String monthlyPrice, {
    required Color color,
    required String imageUrl,
    required IconData icon,
    required String category,
  }) {
    final product = Product(
      name: name,
      price: price,
      monthlyPrice: monthlyPrice,
      icon: icon,
      category: category,
      cashback: 0,
      color: color,
      imageUrl: imageUrl,
      imageGradient: [color, color],
    );
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BnplSimulatorScreen(product: product),
        ),
      ),
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.hardEdge,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Product image
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: color),
              loadingBuilder: (_, child, progress) {
                if (progress == null) return child;
                return Container(
                  color: color,
                  child: const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primaryGreen, strokeWidth: 2),
                  ),
                );
              },
            ),
            // Gradient overlay so text is readable
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.78),
                  ],
                  stops: const [0.35, 1.0],
                ),
              ),
            ),
            // Text content
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  Text(name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(monthlyPrice,
                      style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideshowItem {
  final String imageUrl;
  final String name;
  final String price;
  final String monthly;
  const _SlideshowItem({
    required this.imageUrl,
    required this.name,
    required this.price,
    required this.monthly,
  });
}
