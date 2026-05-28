import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import '../services/language_service.dart';
import '../wallet_state.dart';

// ─── Referral Screen ───────────────────────────────────────────────────────
class ReferralScreen extends StatefulWidget {
  final bool isNavTab;
  const ReferralScreen({super.key, this.isNavTab = false});

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  /// The user's current referral code (mutable – they can customise it).
  String _code = 'WATSIM-789';

  bool _showAll = false;

  // ── Edit-code state ──────────────────────────────────────────────────────
  bool _isEditing = false;
  late TextEditingController _codeController;
  final FocusNode _codeFocus = FocusNode();
  String? _codeError;

  // Set to empty list to show empty state, or populate with data
  final List<_Referral> _allReferrals = const [
    _Referral('Moussa Diop', 'Active', '+2,000 F', 'Today',
        AppColors.primaryGreen),
    _Referral('Sarah Kone', 'Active', '+2,000 F', 'Yesterday',
        AppColors.primaryGreen),
    _Referral(
        'Jean-Marc T.', 'Pending', '0 F', 'Oct 3', AppColors.warning),
    _Referral('Fatou Ba', 'Active', '+2,000 F', 'Oct 1',
        AppColors.primaryGreen),
    _Referral('Ngo Biyong', 'Active', '+2,000 F', 'Sep 28',
        AppColors.primaryGreen),
    _Referral('Alain Fopa', 'Pending', '0 F', 'Sep 25', AppColors.warning),
  ];

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: _code);
  }

  @override
  void dispose() {
    _codeController.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  // ── Validation ───────────────────────────────────────────────────────────
  /// Returns an error string if invalid, null if valid.
  String? _validate(String value, LanguageService lang) {
    final trimmed = value.trim().toUpperCase();
    if (trimmed.isEmpty) {
      return lang.isFrench
          ? 'Le code ne peut pas être vide'
          : 'Code cannot be empty';
    }
    if (trimmed.length < 4) {
      return lang.isFrench
          ? 'Minimum 4 caractères'
          : 'Minimum 4 characters';
    }
    if (trimmed.length > 16) {
      return lang.isFrench
          ? 'Maximum 16 caractères'
          : 'Maximum 16 characters';
    }
    // Allow only letters, digits, and hyphens
    if (!RegExp(r'^[A-Z0-9\-]+$').hasMatch(trimmed)) {
      return lang.isFrench
          ? 'Lettres, chiffres et tirets uniquement'
          : 'Letters, digits and hyphens only';
    }
    return null;
  }

  // ── Enter edit mode ───────────────────────────────────────────────────────
  void _startEditing() {
    setState(() {
      _isEditing = true;
      _codeController.text = _code;
      _codeError = null;
    });
    Future.delayed(const Duration(milliseconds: 80), () {
      _codeFocus.requestFocus();
      _codeController.selection = TextSelection(
          baseOffset: 0, extentOffset: _codeController.text.length);
    });
  }

  // ── Save edited code ──────────────────────────────────────────────────────
  void _saveCode(LanguageService lang) {
    final newCode = _codeController.text.trim().toUpperCase();
    final error = _validate(newCode, lang);
    if (error != null) {
      setState(() => _codeError = error);
      return;
    }
    setState(() {
      _code = newCode;
      _isEditing = false;
      _codeError = null;
    });
    _codeFocus.unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_rounded, color: Colors.white),
          const SizedBox(width: 10),
          Text(lang.isFrench
              ? 'Code de parrainage mis à jour !'
              : 'Referral code updated!'),
        ]),
        backgroundColor: AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ── Cancel editing ────────────────────────────────────────────────────────
  void _cancelEditing() {
    setState(() {
      _isEditing = false;
      _codeError = null;
      _codeController.text = _code;
    });
    _codeFocus.unfocus();
  }

  // ── Copy code ─────────────────────────────────────────────────────────────
  void _copyCode(LanguageService lang) {
    Clipboard.setData(ClipboardData(text: _code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_rounded, color: Colors.white),
          const SizedBox(width: 10),
          Text(lang.codeCopied),
        ]),
        backgroundColor: AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ── Share code ────────────────────────────────────────────────────────────
  void _shareCode(LanguageService lang) {
    final shareText = lang.isFrench
        ? '🎉 Rejoins Watsim et profite de services financiers simples et sécurisés !\n\n'
            'Utilise mon code de parrainage : $_code\n\n'
            'On gagne tous les deux 2 000 FCFA quand tu t\'inscris.\n\n'
            '👉 Télécharge Watsim dès maintenant !'
        : '🎉 Join Watsim — Simple. Secure. Smart. financial services!\n\n'
            'Use my referral code: $_code\n\n'
            'We both earn 2,000 FCFA when you sign up.\n\n'
            '👉 Download Watsim now!';

    // Copy to clipboard first so sharing always works even if the share
    // sheet is unavailable (e.g. on desktop or restricted environments).
    Clipboard.setData(ClipboardData(text: shareText));

    // Show a bottom-sheet share panel that lets the user pick a channel.
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ShareSheet(
        code: _code,
        shareText: shareText,
        lang: lang,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final hasReferrals = _allReferrals.isNotEmpty;
    final visibleReferrals =
        _showAll ? _allReferrals : _allReferrals.take(4).toList();

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: widget.isNavTab
          ? AppBar(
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
                  icon: const Icon(Icons.notifications_outlined,
                      color: Colors.white),
                  onPressed: () {},
                ),
              ],
            )
          : WatsimAppBar(title: lang.referrals, showBack: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero card ────────────────────────────────────────────
            GradientCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lang.referFriends,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lang.referSubtitle,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 14),
                  ),
                  const SizedBox(height: 20),

                  // ── Code box (normal / edit mode) ────────────────
                  _CodeBox(
                    code: _code,
                    isEditing: _isEditing,
                    controller: _codeController,
                    focusNode: _codeFocus,
                    error: _codeError,
                    lang: lang,
                    onEdit: _startEditing,
                    onSave: () => _saveCode(lang),
                    onCancel: _cancelEditing,
                    onChanged: (v) {
                      if (_codeError != null) {
                        setState(() => _codeError = _validate(v, lang));
                      }
                    },
                  ),

                  const SizedBox(height: 16),

                  // ── Copy / Share row ─────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _copyCode(lang),
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGreen,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.copy_rounded,
                                    color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(lang.copy,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          // ✅ Share is now wired up
                          onTap: () => _shareCode(lang),
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.3)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.share_rounded,
                                    color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(lang.share,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (hasReferrals) ...[
              // ── Stats ──────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                      child: _statCard('12', lang.invitedReferrals,
                          Icons.people_rounded, AppColors.primaryGreen)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _statCard(
                          '8',
                          lang.activeReferrals,
                          Icons.verified_user_rounded,
                          AppColors.secondaryGreen)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: _statCard(
                          '16k',
                          lang.totalEarned,
                          Icons.account_balance_wallet_rounded,
                          AppColors.deepTeal)),
                ],
              ),
              const SizedBox(height: 24),

              // ── Referral list ───────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(lang.recentReferrals,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  if (_allReferrals.length > 4)
                    GestureDetector(
                      onTap: () =>
                          setState(() => _showAll = !_showAll),
                      child: Text(
                        _showAll ? lang.showLess : lang.viewAll,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryGreen),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              ...visibleReferrals.map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor:
                                AppColors.primaryGreen.withOpacity(0.15),
                            child: Text(
                              r.name.substring(0, 1),
                              style: const TextStyle(
                                  color: AppColors.secondaryGreen,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(r.name,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary)),
                                const SizedBox(height: 2),
                                StatusChip(
                                  label: r.status,
                                  color: r.statusColor.withOpacity(0.12),
                                  textColor: r.statusColor,
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(r.amount,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryGreen)),
                              Text(r.date,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )),
            ] else ...[
              // ── Empty state ─────────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    vertical: 48, horizontal: 24),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: const Color(0xFFE8F2F1)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color:
                            AppColors.primaryGreen.withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                          Icons.people_outline_rounded,
                          size: 40,
                          color: AppColors.primaryGreen),
                    ),
                    const SizedBox(height: 16),
                    Text(lang.noReferralsYet,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 8),
                    Text(
                      lang.noReferralsBody,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: () => _copyCode(lang),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 28, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.primaryGreen,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.card_giftcard_rounded,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 8),
                            Text(lang.referAndEarn,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // ── Cashback banner ────────────────────────────────────────
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const RewardsScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.deepTeal,
                      AppColors.secondaryGreen,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.rewardsCashback,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            lang.rewardsAvailable,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── How it works ───────────────────────────────────────────
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lang.howItWorks,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  const SizedBox(height: 14),
                  _step('1', lang.step1),
                  _step('2', lang.step2),
                  _step('3', lang.step3),
                  _step('4', lang.step4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(
      String value, String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: color)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 10, color: AppColors.textMuted)),
        ],
      ),
    );
  }

  Widget _step(String num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              color: AppColors.primaryGreen,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(num,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

// ─── Code Box widget (normal + edit mode) ─────────────────────────────────
class _CodeBox extends StatelessWidget {
  final String code;
  final bool isEditing;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? error;
  final LanguageService lang;
  final VoidCallback onEdit;
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final ValueChanged<String> onChanged;

  const _CodeBox({
    required this.code,
    required this.isEditing,
    required this.controller,
    required this.focusNode,
    required this.error,
    required this.lang,
    required this.onEdit,
    required this.onSave,
    required this.onCancel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, anim) =>
          FadeTransition(opacity: anim, child: child),
      child: isEditing
          ? _editingView(context)
          : _displayView(context),
    );
  }

  Widget _displayView(BuildContext context) {
    return Container(
      key: const ValueKey('display'),
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.25),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.yourReferralCode,
            style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
                letterSpacing: 1.2),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  code,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2),
                ),
              ),
              // ✅ Edit button
              GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.edit_rounded,
                          color: Colors.white70, size: 13),
                      const SizedBox(width: 4),
                      Text(
                        lang.isFrench ? 'Modifier' : 'Edit',
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _editingView(BuildContext context) {
    return Container(
      key: const ValueKey('editing'),
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.30),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: error != null
              ? Colors.redAccent.withOpacity(0.7)
              : Colors.white.withOpacity(0.35),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lang.isFrench
                ? 'MODIFIER VOTRE CODE'
                : 'CUSTOMIZE YOUR CODE',
            style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
                letterSpacing: 1.2),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  onChanged: onChanged,
                  onSubmitted: (_) => onSave(),
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 16,
                  style: const TextStyle(
                      color: AppColors.primaryGreen,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    counterText: '',
                  ),
                  cursorColor: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(width: 8),
              // Cancel
              GestureDetector(
                onTap: onCancel,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded,
                      color: Colors.white70, size: 16),
                ),
              ),
              const SizedBox(width: 6),
              // Save
              GestureDetector(
                onTap: onSave,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
          if (error != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.error_outline_rounded,
                    color: Colors.redAccent, size: 13),
                const SizedBox(width: 4),
                Text(
                  error!,
                  style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 6),
            Text(
              lang.isFrench
                  ? 'Lettres, chiffres et tirets • 4–16 caractères'
                  : 'Letters, digits & hyphens • 4–16 characters',
              style: TextStyle(
                  color: Colors.white.withOpacity(0.45),
                  fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── Share bottom sheet ────────────────────────────────────────────────────
class _ShareSheet extends StatelessWidget {
  final String code;
  final String shareText;
  final LanguageService lang;

  const _ShareSheet({
    required this.code,
    required this.shareText,
    required this.lang,
  });

  void _copyAndClose(BuildContext context) {
    Clipboard.setData(ClipboardData(text: shareText));
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.check_circle_rounded, color: Colors.white),
        const SizedBox(width: 10),
        Text(lang.isFrench
            ? 'Message copié dans le presse-papiers !'
            : 'Message copied to clipboard!'),
      ]),
      backgroundColor: AppColors.primaryGreen,
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isFr = lang.isFrench;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: AppColors.textMuted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(4),
            ),
          ),

          Text(
            isFr ? 'Partager votre code' : 'Share your code',
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            isFr
                ? 'Choisissez comment partager $code'
                : 'Choose how to share $code',
            style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),

          // Preview bubble
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.offWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8F2F1)),
            ),
            child: Text(
              shareText,
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.55),
            ),
          ),
          const SizedBox(height: 20),

          // Share options
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _shareOption(
                context,
                icon: Icons.copy_rounded,
                label: isFr ? 'Copier' : 'Copy',
                color: AppColors.deepTeal,
                onTap: () => _copyAndClose(context),
              ),
              _shareOption(
                context,
                icon: Icons.sms_rounded,
                label: 'SMS',
                color: AppColors.primaryGreen,
                onTap: () => _copyAndClose(context),
              ),
              _shareOption(
                context,
                icon: Icons.email_rounded,
                label: isFr ? 'E-mail' : 'Email',
                color: AppColors.secondaryGreen,
                onTap: () => _copyAndClose(context),
              ),
              _shareOption(
                context,
                icon: Icons.share_rounded,
                label: isFr ? 'Autre' : 'Other',
                color: AppColors.warning,
                onTap: () => _copyAndClose(context),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Dismiss
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.offWhite,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE8F2F1)),
              ),
              child: Text(
                isFr ? 'Annuler' : 'Cancel',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shareOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.2)),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color),
          ),
        ],
      ),
    );
  }
}

// ─── Data model ────────────────────────────────────────────────────────────
class _Referral {
  final String name, status, amount, date;
  final Color statusColor;
  const _Referral(
      this.name, this.status, this.amount, this.date, this.statusColor);
}
class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  bool _showAllCashback = false;

  // Cashback amount in integer FCFA (3200 initially)
  int _cashbackAmount = 3200;

  final List<_CashbackEntry> _allCashback = const [
    _CashbackEntry(Icons.shopping_bag_rounded, AppColors.deepTeal,
        'Purchase — Sony WH-1000XM5', 'Oct 12, 2024', '+1,245 FCFA', '5%'),
    _CashbackEntry(Icons.people_alt_rounded, AppColors.secondaryGreen,
        'Referral — Moussa Diop', 'Today', '+2,000 FCFA', 'REFERRAL'),
    _CashbackEntry(Icons.laptop_mac_rounded, AppColors.primaryGreen,
        'Purchase — MacBook Pro M2', 'Oct 1, 2024', '+24,000 FCFA', '2%'),
    _CashbackEntry(Icons.phone_android_rounded, AppColors.warning,
        'Purchase — iPhone 15', 'Sep 20, 2024', '+8,500 FCFA', '3%'),
    _CashbackEntry(Icons.headphones_rounded, AppColors.deepTeal,
        'Purchase — AirPods Pro', 'Sep 10, 2024', '+3,200 FCFA', '4%'),
  ];

  void _showWithdrawSheet(BuildContext context, LanguageService lang) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WithdrawBottomSheet(
        availableBalance: _cashbackAmount,
        onWithdrawSuccess: (int amount) {
          setState(() {
            _cashbackAmount -= amount;
          });
        },
      ),
    );
  }

  void _convertToWatsim(BuildContext context, LanguageService lang) {
    if (_cashbackAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(lang.noCashbackToConvert),
        backgroundColor: AppColors.textMuted,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ));
      return;
    }

    final int converted = _cashbackAmount;

    // Add to wallet
    WalletState.instance.topUp(converted, operator: 'Cashback Rewards');

    // Zero out cashback
    setState(() {
      _cashbackAmount = 0;
    });

    // Format for display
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

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '${fmt(converted)} FCFA ${lang.addedToWallet}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ]),
      backgroundColor: AppColors.primaryGreen,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 3),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final hasCashback = _cashbackAmount > 0;
    final visibleCashback =
        _showAllCashback ? _allCashback : _allCashback.take(3).toList();

    String fmtCashback(int v) {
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

    return Scaffold(
      backgroundColor: AppColors.offWhite,
      appBar: WatsimAppBar(title: lang.rewardsCashbackTitle, showBack: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Balance card ─────────────────────────────────────────
            GradientCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lang.availableCashback,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 6),
                        Text(
                          '${fmtCashback(_cashbackAmount)} FCFA',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          hasCashback
                              ? lang.cashbackBreakdown
                              : (lang.isFrench
                                  ? 'Commencez à parrainer et à acheter !'
                                  : 'Start referring and shopping!'),
                          style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                              height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.card_giftcard_rounded,
                        color: Colors.white, size: 32),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (hasCashback) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _convertToWatsim(context, lang),
                      icon: const Icon(Icons.account_balance_wallet_rounded, size: 16),
                      label: Text(lang.isFrench ? 'Ajouter au portefeuille' : 'Add to Wallet'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showWithdrawSheet(context, lang),
                      icon: const Icon(Icons.account_balance_rounded, size: 16),
                      label: Text(lang.withdrawRewards),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        side: const BorderSide(
                            color: AppColors.primaryGreen, width: 1.5),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 10),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Cashback history ─────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(lang.cashbackHistory,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  if (_allCashback.length > 3)
                    GestureDetector(
                      onTap: () => setState(
                          () => _showAllCashback = !_showAllCashback),
                      child: Text(
                        _showAllCashback ? lang.showLess : lang.viewAll,
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryGreen),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  children: visibleCashback.asMap().entries.map((e) {
                    final isLast = e.key == visibleCashback.length - 1;
                    final entry = e.value;
                    return Column(
                      children: [
                        _cashbackRow(entry.icon, entry.color,
                            entry.title, entry.date, entry.amount, entry.tag),
                        if (!isLast) const Divider(height: 1),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ] else ...[
              // ── Empty / converted state ────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    vertical: 48, horizontal: 24),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE8F2F1)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.account_balance_wallet_rounded,
                          size: 40, color: AppColors.primaryGreen),
                    ),
                    const SizedBox(height: 16),
                    Text(lang.cashbackConverted,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen)),
                    const SizedBox(height: 8),
                    Text(
                      lang.noRewardsBody,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.warning,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.shopping_bag_rounded,
                              color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Text(lang.startShopping,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // ── Badges ─────────────────────────────────────────────
            Text(lang.myBadges,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: [
                _badge(Icons.star_rounded, lang.badgeFirstPurchase,
                    true, AppColors.warning),
                _badge(Icons.people_rounded, lang.badgeActiveReferrer,
                    true, AppColors.primaryGreen),
                _badge(Icons.verified_rounded, lang.badgeKYC,
                    true, AppColors.deepTeal),
                _badge(Icons.military_tech_rounded, lang.badgeTopSpender,
                    false, AppColors.textMuted),
                _badge(Icons.local_fire_department_rounded,
                    lang.badgeSuperActive, false, AppColors.textMuted),
                _badge(Icons.diamond_rounded, lang.badgeVIP,
                    false, AppColors.textMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cashbackRow(IconData icon, Color color, String title, String date,
      String amount, String tag) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(date,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amount,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGreen)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(tag,
                    style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreen)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, String label, bool earned, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: earned ? color.withOpacity(0.08) : AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: earned
              ? color.withOpacity(0.25)
              : const Color(0xFFE8F2F1),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon,
              size: 28,
              color: earned ? color : AppColors.textMuted.withOpacity(0.4)),
          const SizedBox(height: 6),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: earned
                      ? color
                      : AppColors.textMuted.withOpacity(0.5)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}


// ─── Withdrawal Bottom Sheet ───────────────────────────────────────────────
class _WithdrawBottomSheet extends StatefulWidget {
  final int availableBalance;
  final void Function(int amount) onWithdrawSuccess;

  const _WithdrawBottomSheet({
    required this.availableBalance,
    required this.onWithdrawSuccess,
  });

  @override
  State<_WithdrawBottomSheet> createState() => _WithdrawBottomSheetState();
}

class _WithdrawBottomSheetState extends State<_WithdrawBottomSheet> {
  String? _selectedMethod;
  final _phoneCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  bool _isProcessing = false;

  static const _methods = [
    {'id': 'mtn', 'label': 'MTN Mobile Money', 'color': 0xFFFFCC00},
    {'id': 'orange', 'label': 'Orange Money', 'color': 0xFFFF6B00},
    {'id': 'wave', 'label': 'Wave', 'color': 0xFF1ABCFE},
  ];

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  String _fmt(int v) {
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

  void _setAll() {
    _amountCtrl.text = widget.availableBalance.toString();
    setState(() {});
  }

  void _submit(LanguageService lang) {
    if (_selectedMethod == null) {
      _snack(lang.selectMethod, AppColors.textMuted);
      return;
    }
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty) {
      _snack(lang.mobileNumber, AppColors.textMuted);
      return;
    }
    final amount = int.tryParse(_amountCtrl.text.trim().replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      _snack(lang.invalidAmount, AppColors.error);
      return;
    }
    if (amount < 500) {
      _snack(lang.minWithdrawAmount, AppColors.error);
      return;
    }
    if (amount > widget.availableBalance) {
      _snack(lang.amountExceedsBalance, AppColors.error);
      return;
    }
    setState(() => _isProcessing = true);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      Navigator.pop(context);
      widget.onWithdrawSuccess(amount);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(lang.withdrawSuccess,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                Text(lang.withdrawProcessing,
                    style: const TextStyle(fontSize: 11, color: Colors.white70)),
              ],
            ),
          ),
        ]),
        backgroundColor: AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 4),
      ));
    });
  }

  void _snack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      duration: const Duration(seconds: 2),
    ));
  }

  int get _parsedAmount {
    final v = int.tryParse(_amountCtrl.text.trim().replaceAll(',', ''));
    return v ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final amt = _parsedAmount;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0E0E0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Title row
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.account_balance_rounded,
                      color: AppColors.primaryGreen, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lang.withdrawTitle,
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary)),
                      Text(lang.withdrawSubtitle,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Available balance
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryGreen.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded, color: AppColors.warning, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    '${lang.availableCashback}: ${_fmt(widget.availableBalance)} FCFA',
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryGreen),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Rewards-only notice
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.warning.withOpacity(0.25)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: AppColors.warning, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(lang.rewardsOnlyNote,
                        style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.warning,
                            fontWeight: FontWeight.w500,
                            height: 1.5)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Method label
            Text(lang.withdrawMethod,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 10),
            // Method cards
            Row(
              children: List.generate(_methods.length, (i) {
                final m = _methods[i];
                final id = m['id'] as String;
                final selected = _selectedMethod == id;
                final color = Color(m['color'] as int);
                final label = m['label'] as String;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i < 2 ? 8.0 : 0),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedMethod = id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 6),
                        decoration: BoxDecoration(
                          color: selected
                              ? color.withOpacity(0.1)
                              : const Color(0xFFF8F8F8),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? color
                                : const Color(0xFFE8F2F1),
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.18),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Image.asset(
                                  id == 'mtn'
                                      ? 'assets/images/momo.png'
                                      : id == 'orange'
                                          ? 'assets/images/orange-money.png'
                                          : 'assets/images/Wave.png',
                                  width: 26,
                                  height: 26,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? color
                                        : AppColors.textSecondary),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: selected
                                    ? color
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),
            // Phone number
            Text(lang.mobileNumber,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                hintText: lang.enterPhoneNumber,
                prefixIcon: const Icon(Icons.phone_rounded,
                    color: AppColors.primaryGreen, size: 20),
                prefixText: '+237 ',
                prefixStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            // Amount field
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(lang.withdrawAmount,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary)),
                GestureDetector(
                  onTap: _setAll,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(lang.withdrawAll,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryGreen)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(
                hintText: '0',
                prefixIcon: Icon(Icons.account_balance_wallet_outlined,
                    color: AppColors.primaryGreen, size: 20),
                suffixText: 'FCFA',
                suffixStyle: TextStyle(
                    fontSize: 14,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600),
              ),
              onChanged: (_) => setState(() {}),
            ),
            // Summary
            if (amt > 0) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8F2F1)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(lang.processingFee,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        Text(lang.free,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryGreen)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Divider(height: 1),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(lang.youWillReceive,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary)),
                        Text('${_fmt(amt)} FCFA',
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryGreen)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            // Submit button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : () => _submit(lang),
                style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16)),
                child: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(lang.confirmWithdraw,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CashbackEntry {
  final IconData icon;
  final Color color;
  final String title, date, amount, tag;
  const _CashbackEntry(
      this.icon, this.color, this.title, this.date, this.amount, this.tag);
}
