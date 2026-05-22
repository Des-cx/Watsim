import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../services/language_service.dart';
import '../order_state.dart';
import 'referral_screen.dart';
import 'rewards_screen.dart';
import 'notifications_screen.dart';
import 'splash_screen.dart';
import 'security_screen.dart';
import 'help_support_screen.dart';
import 'about_screen.dart';

export 'rewards_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        title: const SizedBox(
          width: 40,
          height: 40,
          child: Image(
            image: AssetImage('assets/images/logo_green.png'),
            fit: BoxFit.contain,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet_outlined,
                color: Colors.white),
            onPressed: () {},
          ),
          Stack(
            alignment: Alignment.topRight,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined,
                    color: Colors.white),
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationsScreen())),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ── User info card ──────────────────────────────────────────────────
            AppCard(
              child: Row(
                children: [
                  Stack(
                    children: [
                      const CircleAvatar(
                        radius: 36,
                        backgroundColor: Color(0xFFE8F5E9),
                        child: Icon(Icons.person_rounded,
                            size: 40, color: AppColors.secondaryGreen),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryGreen,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt_rounded,
                              size: 12, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Jean-Marc TCHALA',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                        const SizedBox(height: 4),
                        const Text('+237 670 123 456',
                            style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.verified_rounded,
                                size: 14, color: AppColors.primaryGreen),
                            const SizedBox(width: 4),
                            Text(lang.identityVerified,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryGreen)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined,
                        color: AppColors.textMuted, size: 20),
                    onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AccountEditScreen())),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ── Credit score card ─────────────────────────────────
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lang.creditScore,
                            style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        const Text('750',
                            style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryGreen)),
                        Text(lang.excellent,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryGreen)),
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 70,
                    height: 70,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: 0.75,
                          strokeWidth: 7,
                          backgroundColor: AppColors.divider,
                          valueColor: AlwaysStoppedAnimation(
                              AppColors.primaryGreen),
                        ),
                        Text('75%',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // ── BNPL Credit Card (same format as home screen) ─────
            Builder(builder: (context) {
              const int creditLimit = 150000;
              final int usedCredit = OrderState.instance.orders
                  .where((o) => !o.isDemo)
                  .fold(0, (sum, o) => sum + o.basePrice);
              final int availableCredit = (creditLimit - usedCredit).clamp(0, creditLimit);
              final double usedFraction = (usedCredit / creditLimit).clamp(0.0, 1.0);
              final bool isOverLimit = usedCredit > creditLimit;
              final bool hasOrders = OrderState.instance.orders.isNotEmpty;
              final int usedPercent = (usedFraction * 100).round();

              String fmt(int v) {
                final s = v.toString();
                if (s.length <= 3) return s;
                final cut = s.length % 3;
                final parts = <String>[];
                if (cut > 0) parts.add(s.substring(0, cut));
                for (int i = cut; i < s.length; i += 3) {
                  parts.add(s.substring(i, i + 3));
                }
                return parts.join(',');
              }

              return AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Header row ──────────────────────────────────
                    Row(
                      children: [
                        Icon(
                          isOverLimit
                              ? Icons.warning_amber_rounded
                              : Icons.credit_score_rounded,
                          color: isOverLimit
                              ? Colors.orange
                              : AppColors.primaryGreen,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(lang.bnplCredit,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary)),
                        ),
                        StatusChip(
                            label: isOverLimit ? lang.overLimit : lang.active,
                            color: isOverLimit
                                ? Colors.orange.withOpacity(0.12)
                                : AppColors.primaryGreen.withOpacity(0.12),
                            textColor: isOverLimit
                                ? Colors.orange
                                : AppColors.secondaryGreen),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // ── State-dependent body ─────────────────────────
                    if (!hasOrders) ...[
                      Text(
                        '${lang.availableCredit} ${fmt(creditLimit)} FCFA',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        lang.shopInstallments,
                        style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary),
                      ),
                    ] else if (isOverLimit) ...[
                      Text(
                        '${fmt(usedCredit)} / ${fmt(creditLimit)} FCFA',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline_rounded,
                                color: Colors.orange, size: 14),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                lang.aboveLimit,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.orange,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      AppProgressBar(value: 1.0, color: Colors.orange),
                    ] else ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              '${fmt(usedCredit)} / ${fmt(creditLimit)} FCFA',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary),
                            ),
                          ),
                          Text(
                            '$usedPercent% ${lang.usedPercent}',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: usedPercent >= 80
                                    ? Colors.orange
                                    : AppColors.textSecondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      AppProgressBar(value: usedFraction),
                      const SizedBox(height: 4),
                      Text(
                        '${fmt(availableCredit)} ${lang.fcfaRemaining}',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary),
                      ),
                    ],

                    const SizedBox(height: 12),
                    // ── Footer row ──────────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            isOverLimit
                                ? lang.repayCredit
                                : lang.tapShopBnpl,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded,
                            color: AppColors.textMuted, size: 18),
                      ],
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 20),

            // ── Menu items ────────────────────────────────────────
            _menuSection(context, lang.accountBenefits, [
              _MenuItem(
                icon: Icons.card_giftcard_rounded,
                color: AppColors.primaryGreen,
                title: lang.myReferrals,
                subtitle: lang.referralCode,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ReferralScreen())),
              ),
              _MenuItem(
                icon: Icons.stars_rounded,
                color: AppColors.warning,
                title: lang.rewardsCashback,
                subtitle: lang.rewardsAvailable,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => RewardsScreen())),
              ),
            ]),
            const SizedBox(height: 12),

            _menuSection(context, lang.settings, [
              _MenuItem(
                icon: Icons.person_outline_rounded,
                color: AppColors.secondaryGreen,
                title: lang.myAccount,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AccountEditScreen())),
              ),
              _MenuItem(
                icon: Icons.notifications_outlined,
                color: AppColors.primaryGreen,
                title: lang.notifications,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationsScreen())),
              ),
              _MenuItem(
                icon: Icons.shield_outlined,
                color: const Color(0xFF1565C0),
                title: lang.security,
                subtitle: lang.securitySubtitle,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SecurityScreen())),
              ),
              // ── Language toggle row ──────────────────────────────
              _LanguageToggleItem(lang: lang),
            ]),
            const SizedBox(height: 12),

            _menuSection(context, lang.support, [
              _MenuItem(
                icon: Icons.help_outline_rounded,
                color: AppColors.warning,
                title: lang.helpSupport,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const HelpSupportScreen())),
              ),
              _MenuItem(
                icon: Icons.info_outline_rounded,
                color: AppColors.textSecondary,
                title: lang.about,
                subtitle: lang.version,
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AboutScreen())),
              ),
            ]),
            const SizedBox(height: 16),

            // ── Logout ────────────────────────────────────────────
            GestureDetector(
              onTap: () => _confirmLogout(context, lang),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppColors.error.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded,
                        color: AppColors.error, size: 20),
                    const SizedBox(width: 12),
                    Text(lang.signOut,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _menuSection(
      BuildContext context, String title, List<Widget> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title.toUpperCase(),
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
                letterSpacing: 1)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8F2F1)),
          ),
          child: Column(
            children: items.asMap().entries.map((e) {
              final isLast = e.key == items.length - 1;
              return Column(
                children: [
                  e.value,
                  if (!isLast)
                    const Divider(height: 1, indent: 66),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  void _confirmLogout(BuildContext context, LanguageService lang) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(lang.signOutConfirmTitle,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(lang.signOutConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(100, 40),
            ),
            child: Text(lang.signOut),
          ),
        ],
      ),
    );
  }
}

// ─── Language Toggle Item ─────────────────────────────────────────────────
class _LanguageToggleItem extends StatelessWidget {
  final LanguageService lang;
  const _LanguageToggleItem({required this.lang});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.textSecondary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.language_rounded,
                color: AppColors.textSecondary, size: 18),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(lang.language,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
          ),
          // FR / EN toggle
          GestureDetector(
            onTap: () => lang.toggle(),
            child: Container(
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.offWhite,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE8F2F1), width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // FR side
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: lang.isFrench
                          ? AppColors.primaryGreen
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      'FR',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: lang.isFrench ? Colors.white : AppColors.textMuted,
                      ),
                    ),
                  ),
                  // EN side
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: !lang.isFrench
                          ? AppColors.primaryGreen
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      'EN',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: !lang.isFrench ? Colors.white : AppColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  const _MenuItem({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(title,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary)),
      subtitle: subtitle != null
          ? Text(subtitle!,
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted))
          : null,
      trailing: const Icon(Icons.chevron_right_rounded,
          color: AppColors.textMuted, size: 18),
      onTap: onTap,
    );
  }
}

// ─── Account Edit Screen ──────────────────────────────────────────────────
class AccountEditScreen extends StatelessWidget {
  const AccountEditScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: WatsimAppBar(title: lang.myAccountTitle, showBack: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Center(
              child: Stack(
                children: [
                  const CircleAvatar(
                    radius: 50,
                    backgroundColor: Color(0xFFE8F5E9),
                    child: Icon(Icons.person_rounded,
                        size: 56, color: AppColors.secondaryGreen),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.camera_alt_rounded,
                          size: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _field(lang.firstName, 'Jean-Marc'),
            const SizedBox(height: 14),
            _field(lang.lastName, 'TCHALA'),
            const SizedBox(height: 14),
            _field(lang.phoneNumber, '+237 670 123 456'),
            const SizedBox(height: 14),
            _field(lang.email, 'jmtchala@email.com'),
            const SizedBox(height: 14),
            _field(lang.city, 'Yaoundé'),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(children: [
                      const Icon(Icons.check_circle_rounded,
                          color: Colors.white),
                      const SizedBox(width: 10),
                      Text(lang.profileUpdated),
                    ]),
                    backgroundColor: AppColors.primaryGreen,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                );
              },
              child: Text(lang.saveChanges),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, String value) {
    return TextField(
      decoration: InputDecoration(labelText: label),
      controller: TextEditingController(text: value),
    );
  }
}
