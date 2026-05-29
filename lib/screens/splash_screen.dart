import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/shared_widgets.dart';
import 'otp_screen.dart';
import '../main.dart';
import '../services/language_service.dart';

// ─── Splash Screen ────────────────────────────────────────────────────────
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _scale;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2800));
    _fade = CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn));
    _scale = Tween<double>(begin: 0.72, end: 1.0).animate(CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.5, curve: Curves.elasticOut)));
    _progress = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.2, 0.95, curve: Curves.easeInOut)));
    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 3200), () {
      if (mounted) {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (_) => const PartnersSplashScreen()));
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Logo — white version for dark background
                        Image.asset(
                          'assets/images/logo_green.png',
                          width: 180,
                          height: 180,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text('W',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 80,
                                    fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 40, 52),
              child: AnimatedBuilder(
                animation: _progress,
                builder: (_, __) => Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _progress.value,
                        backgroundColor: Colors.white.withOpacity(0.12),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primaryGreen),
                        minHeight: 4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Builder(builder: (ctx) {
                      final lang = LanguageProvider.of(ctx);
                      return Column(
                        children: [
                          Text(lang.loadingUniverse,
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.38),
                                  fontSize: 11,
                                  letterSpacing: 0.3)),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 18,
                                height: 18,
                                decoration: const BoxDecoration(
                                  color: AppColors.secondaryGreen,
                                  shape: BoxShape.circle,
                                ),
                                child: ClipOval(
                                  child: Image.asset('assets/cm_flag.png',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                          Icons.flag, color: Colors.white, size: 12)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(lang.cameroun,
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.45),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.5)),
                            ],
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Partners Splash Screen ───────────────────────────────────────────────
/// Displays after the main splash. Shows "Trusted by our partners" headline,
/// then cycles through each partner logo with a smooth crossfade + gentle
/// scale-up, before transitioning to the onboarding flow.
class PartnersSplashScreen extends StatefulWidget {
  const PartnersSplashScreen({super.key});
  @override
  State<PartnersSplashScreen> createState() => _PartnersSplashScreenState();
}

class _PartnersSplashScreenState extends State<PartnersSplashScreen>
    with TickerProviderStateMixin {
  // ── Partner logo assets ─────────────────────────────────────────────────
  static const List<String> _partners = [
    'assets/images/Partner_1 (1).png',
    'assets/images/Partner_1 (2).png',
    'assets/images/Partner_1 (3).png',
  ];

  // Timing constants (ms)
  static const int _holdDuration    = 1200; // time each logo is fully visible
  static const int _fadeDuration    = 600;  // crossfade between logos
  static const int _introDuration   = 700;  // initial "Powered by" text fade-in
  static const int _exitDuration    = 500;  // final fade-to-black before push

  // ── Animation controllers ───────────────────────────────────────────────
  late AnimationController _introCtrl;   // fades in the headline text
  late AnimationController _logoCtrl;    // drives crossfade + scale for current logo
  late AnimationController _exitCtrl;    // fades the whole screen out at the end

  late Animation<double> _introFade;
  late Animation<double> _logoFade;
  late Animation<double> _logoScale;
  late Animation<double> _exitFade;

  // ── State ───────────────────────────────────────────────────────────────
  int _currentIndex = 0;
  int _prevIndex    = 0;        // kept for crossfade-out of the old logo
  bool _showPrev    = false;    // while true, the previous logo fades out

  @override
  void initState() {
    super.initState();

    // Headline intro
    _introCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: _introDuration));
    _introFade = CurvedAnimation(parent: _introCtrl, curve: Curves.easeOut);

    // Per-logo entrance animation
    _logoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: _fadeDuration));
    _logoFade  = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOut);
    _logoScale = Tween<double>(begin: 0.88, end: 1.0).animate(
        CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOut));

    // Exit fade
    _exitCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: _exitDuration));
    _exitFade = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn));

    _startSequence();
  }

  /// Runs: headline in → logo 0 → logo 1 → logo 2 → exit fade → push.
  Future<void> _startSequence() async {
    await Future.delayed(const Duration(milliseconds: 150));

    // 1. Fade in headline text
    _introCtrl.forward();
    await Future.delayed(const Duration(milliseconds: _introDuration + 200));

    // 2. Cycle through each partner logo
    for (int i = 0; i < _partners.length; i++) {
      if (!mounted) return;
      setState(() {
        _prevIndex   = _currentIndex;
        _currentIndex = i;
        _showPrev    = i > 0; // show fade-out of previous only after first
      });

      _logoCtrl.forward(from: 0.0);

      // Hold + fade time before advancing
      await Future.delayed(
          const Duration(milliseconds: _holdDuration + _fadeDuration));

      if (!mounted) return;
      setState(() => _showPrev = false);
    }

    // 3. Brief pause on last logo, then fade out the whole screen
    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    _exitCtrl.forward();
    await Future.delayed(const Duration(milliseconds: _exitDuration + 100));

    // 4. Navigate to onboarding
    if (mounted) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const OnboardingScreen()));
    }
  }

  @override
  void dispose() {
    _introCtrl.dispose();
    _logoCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return FadeTransition(
      opacity: _exitFade,
      child: Scaffold(
        backgroundColor: AppColors.primaryDark,
        body: SafeArea(
          child: Column(
            children: [
              // ── Top: Watsim logo mark (small, anchoring the screen) ─────
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: FadeTransition(
                  opacity: _introFade,
                  child: Column(
                    children: [
                      Image.asset(
                        'assets/images/logo_green.png',
                        width: 56,
                        height: 56,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const SizedBox(
                          width: 56,
                          height: 56,
                          child: Center(
                            child: Text('W',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 32,
                                    fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        lang.trustedByPartners,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.42),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Centre: partner logo carousel ───────────────────────────
              Expanded(
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Previous logo fading OUT (crossfade effect)
                      if (_showPrev)
                        FadeTransition(
                          opacity: Tween<double>(begin: 1.0, end: 0.0).animate(
                              CurvedAnimation(
                                  parent: _logoCtrl, curve: Curves.easeIn)),
                          child: _PartnerLogo(path: _partners[_prevIndex]),
                        ),

                      // Current logo fading + scaling IN
                      FadeTransition(
                        opacity: _logoFade,
                        child: ScaleTransition(
                          scale: _logoScale,
                          child: _PartnerLogo(path: _partners[_currentIndex]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Bottom: dot indicators + tagline ───────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 48),
                child: Column(
                  children: [
                    // Dots
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_partners.length, (i) {
                        final active = i == _currentIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width:  active ? 24 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primaryGreen
                                : Colors.white.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      lang.simpleSmart,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.30),
                        fontSize: 12,
                        letterSpacing: 0.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders a single partner logo inside a frosted card container.
class _PartnerLogo extends StatelessWidget {
  final String path;
  const _PartnerLogo({required this.path});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      height: 240,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
            color: AppColors.primaryGreen.withOpacity(0.18), width: 1.2),
      ),
      padding: const EdgeInsets.all(32),
      child: Image.asset(
        path,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Center(
          child: Icon(Icons.business_rounded,
              color: Colors.white.withOpacity(0.4), size: 60),
        ),
      ),
    );
  }
}

// ─── Onboarding Screen ────────────────────────────────────────────────────
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  List<_OnboardData> _buildPages(LanguageService lang) => [
    _OnboardData(
      imagePath: 'assets/images/onboard_oscar.jpg',
      title: lang.onboard1Title,
      subtitle: lang.onboard1Subtitle,
      color: AppColors.primaryGreen,
    ),
    _OnboardData(
      imagePath: 'assets/images/onboard_hisense.jpg',
      title: lang.onboard2Title,
      subtitle: lang.onboard2Subtitle,
      color: AppColors.secondaryGreen,
    ),
    _OnboardData(
      imagePath: 'assets/images/onboard_mwad.jpg',
      title: lang.onboard3Title,
      subtitle: lang.onboard3Subtitle,
      color: AppColors.deepTeal,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    final pages = _buildPages(lang);
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final p = pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 36, vertical: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Illustration card
                        Container(
                          width: 280,
                          height: 280,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                                color: p.color.withOpacity(0.25), width: 1),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            p.imagePath,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(Icons.business_rounded,
                                  size: 80, color: p.color),
                            ),
                          ),
                        ),
                        const SizedBox(height: 48),
                        Text(p.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                height: 1.25)),
                        const SizedBox(height: 18),
                        Text(p.subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.62),
                                fontSize: 15,
                                height: 1.6)),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Page indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                pages.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _page == i ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _page == i
                        ? AppColors.primaryGreen
                        : Colors.white.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 36),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      if (_page < pages.length - 1) {
                        _controller.nextPage(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeInOut);
                      } else {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const RegisterScreen()));
                      }
                    },
                    child: Text(
                        _page < pages.length - 1 ? lang.next : lang.createMyAccount),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: () => Navigator.pushReplacement(context,
                        MaterialPageRoute(builder: (_) => const LoginScreen())),
                    child: Text(lang.iAlreadyHaveAccount,
                        style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}

class _OnboardData {
  final String imagePath;
  final String title;
  final String subtitle;
  final Color color;
  const _OnboardData(
      {required this.imagePath,
      required this.title,
      required this.subtitle,
      required this.color});
}

// ─── Register Screen ──────────────────────────────────────────────────────
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool _agreed = false;
  bool _loading = false;

  void _submit() async {
    if (!_agreed) return;
    setState(() => _loading = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) {
      setState(() => _loading = false);
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => const OtpScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar: back arrow left, WATSIM centered
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Center(
                      child: Image(
                        image: AssetImage('assets/images/logo_green.png'),
                        width: 64,
                        height: 64,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 12),
              Text(lang.createMyAccountTitle,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(lang.fillInYourInfo,
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.6), fontSize: 15)),
              const SizedBox(height: 28),
              // Form Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(lang.phoneNumberLabel),
                    const SizedBox(height: 6),
                    TextField(
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        hintText: '6XX XXX XXX',
                        prefixText: '+237  ',
                        prefixStyle: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _label(lang.isFrench ? 'Code de parrainage' : 'Referral Code'),
                        const Spacer(),
                        Text(lang.optional,
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        hintText: lang.isFrench ? 'Ex: WATSIM-123' : 'Ex: WATSIM-123',
                        prefixIcon: const Icon(Icons.card_giftcard_rounded,
                            color: AppColors.primaryGreen, size: 20),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Terms
                    GestureDetector(
                      onTap: () => setState(() => _agreed = !_agreed),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Checkbox(
                            value: _agreed,
                            onChanged: (v) =>
                                setState(() => _agreed = v ?? false),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textSecondary),
                                  children: [
                                    TextSpan(text: lang.acceptTerms),
                                    TextSpan(
                                        text: lang.generalTerms,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryGreen)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _agreed && !_loading ? _submit : null,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(lang.continueLabel),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward_rounded, size: 18),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: GestureDetector(
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen())),
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textSecondary),
                            children: [
                              TextSpan(text: lang.alreadyHaveAccount),
                              TextSpan(
                                  text: lang.signIn,
                                  style: const TextStyle(
                                      color: AppColors.primaryGreen,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
          letterSpacing: 1));
}

// ─── Login Screen ─────────────────────────────────────────────────────────
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;
  bool _pinVisible = false;

  void _login() async {
    setState(() => _loading = true);
    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted) {
      setState(() => _loading = false);
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const MainShell()));
    }
  }

  void _showBiometricScan() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _FingerprintScanSheet(),
    ).then((authenticated) {
      if (authenticated == true && mounted) {
        _login();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return Scaffold(
          backgroundColor: AppColors.primaryDark,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
            children: [
              // Top bar with back arrow and WATSIM centered
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Center(
                      child: Image(
                        image: AssetImage('assets/images/logo_green.png'),
                        width: 64,
                        height: 64,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 16),
              const SizedBox(height: 40),
              // Login card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lang.welcomeBack,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(lang.signInToAccount,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 14)),
                    const SizedBox(height: 24),
                    // Phone field
                    Text(lang.phoneNumberField,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white54,
                            letterSpacing: 1)),
                    const SizedBox(height: 8),
                    TextField(
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: '6XX XXX XXX',
                        hintStyle:
                            const TextStyle(color: AppColors.textMuted),
                        prefixText: '+237  ',
                        prefixStyle: const TextStyle(
                            color: AppColors.primaryGreen,
                            fontWeight: FontWeight.w700,
                            fontSize: 15),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                                color: AppColors.primaryGreen, width: 1.5)),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(lang.pinCode,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white54,
                            letterSpacing: 1)),
                    const SizedBox(height: 8),
                    TextField(
                      obscureText: !_pinVisible,
                      style: const TextStyle(
                          color: AppColors.textPrimary, fontSize: 20),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        hintText: '••••',
                        hintStyle:
                            const TextStyle(color: AppColors.textMuted),
                        prefixIcon: const Icon(Icons.lock_outline_rounded,
                            color: AppColors.textMuted),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _pinVisible
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () =>
                              setState(() => _pinVisible = !_pinVisible),
                        ),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                                color: AppColors.primaryGreen, width: 1.5)),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {},
                        child: Text(lang.forgotPin,
                            style: const TextStyle(
                                color: AppColors.primaryGreen,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ElevatedButton(
                      onPressed: _loading ? null : _login,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Text(lang.signInButton),
                    ),
                    const SizedBox(height: 20),
                    const DividerWithText(text: 'OR'),
                    const SizedBox(height: 20),
                    // Biometrics
                    Center(
                      child: GestureDetector(
                        onTap: _showBiometricScan,
                        child: Column(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen.withOpacity(0.12),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: AppColors.primaryGreen.withOpacity(0.35),
                                    width: 1.5),
                              ),
                              child: const Icon(Icons.fingerprint_rounded,
                                  color: AppColors.primaryGreen, size: 34),
                            ),
                            const SizedBox(height: 8),
                            Text(lang.useBiometrics,
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const RegisterScreen())),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                        fontSize: 14, color: Colors.white54),
                    children: [
                      TextSpan(text: lang.noAccountYet),
                      TextSpan(
                          text: lang.register,
                          style: const TextStyle(
                              color: AppColors.primaryGreen,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/logo_green.png',
                    width: 12,
                    height: 12,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(width: 6),
                  Text(lang.securedByWatsim,
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.25),
                          fontSize: 10,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Fingerprint Scan Bottom Sheet ───────────────────────────────────────
enum _ScanState { waiting, scanning, success, failed }

class _FingerprintScanSheet extends StatefulWidget {
  const _FingerprintScanSheet();
  @override
  State<_FingerprintScanSheet> createState() => _FingerprintScanSheetState();
}

class _FingerprintScanSheetState extends State<_FingerprintScanSheet>
    with TickerProviderStateMixin {
  _ScanState _state = _ScanState.waiting;

  // Pulse ring animation
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseScale;
  late Animation<double> _pulseOpacity;

  // Scan line sweep animation
  late AnimationController _scanCtrl;
  late Animation<double> _scanLine;

  // Icon pop animation (success/fail)
  late AnimationController _popCtrl;
  late Animation<double> _popScale;

  @override
  void initState() {
    super.initState();

    // Idle pulse
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat();
    _pulseScale = Tween<double>(begin: 1.0, end: 1.55).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut));
    _pulseOpacity = Tween<double>(begin: 0.45, end: 0.0).animate(
        CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut));

    // Scan sweep
    _scanCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600));
    _scanLine = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _scanCtrl, curve: Curves.easeInOut));

    // Pop
    _popCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _popScale = Tween<double>(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _popCtrl, curve: Curves.elasticOut));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _scanCtrl.dispose();
    _popCtrl.dispose();
    super.dispose();
  }

  Future<void> _startScan() async {
    if (_state == _ScanState.scanning) return;
    setState(() => _state = _ScanState.scanning);
    _pulseCtrl.stop();
    _scanCtrl.forward(from: 0.0);
    // Simulate scan processing
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    // 85% chance success for realistic feel
    final success = DateTime.now().millisecond % 10 < 9;
    setState(() => _state = success ? _ScanState.success : _ScanState.failed);
    _popCtrl.forward(from: 0.0);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    if (success) {
      Navigator.pop(context, true);
    } else {
      // Reset to try again
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      setState(() => _state = _ScanState.waiting);
      _scanCtrl.reset();
      _pulseCtrl.repeat();
    }
  }

  Color get _ringColor {
    switch (_state) {
      case _ScanState.success: return const Color(0xFF4DB049);
      case _ScanState.failed:  return const Color(0xFFE53935);
      default:                 return const Color(0xFF4DB049);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF012E2B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(bottom: 28),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Text(
            _state == _ScanState.success
                ? lang.scanVerified
                : _state == _ScanState.failed
                    ? lang.scanNotRecognised
                    : _state == _ScanState.scanning
                        ? lang.scanScanning
                        : lang.scanTouchToVerify,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            _state == _ScanState.failed
                ? lang.scanTryAgain
                : lang.scanPlaceFinger,
            style: TextStyle(
                color: Colors.white.withOpacity(0.5), fontSize: 13),
          ),
          const SizedBox(height: 40),

          // ── Fingerprint sensor widget ─────────────────────────────────
          GestureDetector(
            onTap: _startScan,
            child: SizedBox(
              width: 160,
              height: 160,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Pulse ring (idle only)
                  if (_state == _ScanState.waiting)
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, __) => Transform.scale(
                        scale: _pulseScale.value,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: const Color(0xFF4DB049)
                                    .withOpacity(_pulseOpacity.value),
                                width: 2.5),
                          ),
                        ),
                      ),
                    ),

                  // Sensor circle background
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.07),
                      border: Border.all(color: _ringColor.withOpacity(0.4), width: 2),
                    ),
                  ),

                  // Scan line sweep (scanning state)
                  if (_state == _ScanState.scanning)
                    ClipOval(
                      child: SizedBox(
                        width: 120,
                        height: 120,
                        child: AnimatedBuilder(
                          animation: _scanLine,
                          builder: (_, __) {
                            return CustomPaint(
                              painter: _ScanLinePainter(_scanLine.value),
                            );
                          },
                        ),
                      ),
                    ),

                  // Fingerprint icon
                  if (_state == _ScanState.waiting || _state == _ScanState.scanning)
                    Icon(
                      Icons.fingerprint_rounded,
                      size: 72,
                      color: _state == _ScanState.scanning
                          ? const Color(0xFF4DB049)
                          : Colors.white.withOpacity(0.6),
                    ),

                  // Success / fail icon
                  if (_state == _ScanState.success || _state == _ScanState.failed)
                    ScaleTransition(
                      scale: _popScale,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _ringColor.withOpacity(0.15),
                        ),
                        child: Icon(
                          _state == _ScanState.success
                              ? Icons.check_rounded
                              : Icons.close_rounded,
                          color: _ringColor,
                          size: 44,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 36),

          // Cancel button
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(lang.cancelLabel,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.45), fontSize: 14)),
          ),
        ],
      ),
    );
  }
}

/// Paints a sweeping gradient "scan line" from top to bottom.
class _ScanLinePainter extends CustomPainter {
  final double progress; // 0.0 → 1.0
  _ScanLinePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * progress;

    // Trailing fill (already-scanned tint)
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF4DB049).withOpacity(0.18),
          const Color(0xFF4DB049).withOpacity(0.05),
        ],
        stops: const [0.0, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, y));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, y), fillPaint);

    // Bright scan line
    final linePaint = Paint()
      ..color = const Color(0xFF4DB049).withOpacity(0.85)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);

    // Glow below the line
    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF4DB049).withOpacity(0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, y, size.width, 22));
    canvas.drawRect(Rect.fromLTWH(0, y, size.width, 22), glowPaint);
  }

  @override
  bool shouldRepaint(_ScanLinePainter old) => old.progress != progress;
}
