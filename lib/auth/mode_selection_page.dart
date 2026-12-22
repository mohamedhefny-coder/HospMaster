import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hospmaster/auth/account_button.dart';
import 'package:hospmaster/auth/admin_panel_gate.dart';
import 'package:hospmaster/auth/service_access.dart';
import 'package:hospmaster/auth/subscriber_gate.dart';
import 'package:hospmaster/shared/contact_us_page.dart';
import 'package:hospmaster/shared/install_app_buttons.dart';
import 'package:hospmaster/surgery/admin_access.dart';
import 'package:hospmaster/surgery/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModeSelectionPage extends StatefulWidget {
  const ModeSelectionPage({
    super.key,
    required this.dashboardBuilder,
    this.isArabic = true,
    this.autoOpen = false,
  });

  final DashboardBuilder dashboardBuilder;
  final bool isArabic;

  /// The mode picker remains the launch screen even for signed-in users.
  final bool autoOpen;

  @override
  State<ModeSelectionPage> createState() => _ModeSelectionPageState();
}

class _ModeSelectionPageState extends State<ModeSelectionPage>
    with SingleTickerProviderStateMixin {
  bool _opened = false;
  int _pendingRequests = 0;
  StreamSubscription<AuthState>? _authSub;
  late final AnimationController _entryController;
  late final Animation<double> _entryAnimation;

  bool get isArabic => widget.isArabic;
  DashboardBuilder get dashboardBuilder => widget.dashboardBuilder;

  String tr(String ar, String en) => isArabic ? ar : en;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _entryAnimation = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _entryController.forward();
    _loadPendingRequests();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoOpen());
    if (SurgerySupabaseConfig.isConfigured) {
      _authSub = Supabase.instance.client.auth.onAuthStateChange.listen(
        (state) {
          _loadPendingRequests();
          if (state.event == AuthChangeEvent.signedIn ||
              state.event == AuthChangeEvent.initialSession) {
            _autoOpen();
          }
        },
        onError: (Object error) {
          if (!mounted || error is! AuthException) return;
          ScaffoldMessenger.maybeOf(
            context,
          )?.showSnackBar(SnackBar(content: Text(error.message)));
        },
      );
    }
  }

  @override
  void dispose() {
    _entryController.dispose();
    _authSub?.cancel();
    super.dispose();
  }

  /// Admin only: counts the access requests waiting for review.
  Future<void> _loadPendingRequests() async {
    if (!_signedIn || !isAdminUser(Supabase.instance.client.auth.currentUser)) {
      if (_pendingRequests != 0 && mounted) {
        setState(() => _pendingRequests = 0);
      }
      return;
    }
    try {
      final entries = await ServiceAccessRepository().listAll();
      final count = entries
          .where((e) => e.status == AccessStatus.pending && e.service != null)
          .length;
      if (mounted) setState(() => _pendingRequests = count);
    } catch (_) {
      // The badge stays hidden when the requests cannot be loaded.
    }
  }

  void _autoOpen() {
    if (!mounted || !widget.autoOpen || !_signedIn) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    _openDashboard(context, isGuest: false);
  }

  void _openDashboard(BuildContext context, {required bool isGuest}) {
    if (_opened) return;
    _opened = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => isGuest
            ? dashboardBuilder(context, true, null)
            : SubscriberGate(
                dashboardBuilder: dashboardBuilder,
                isArabic: isArabic,
                signedOutBuilder: (_) => ModeSelectionPage(
                  dashboardBuilder: dashboardBuilder,
                  isArabic: isArabic,
                ),
              ),
      ),
    );
  }

  bool get _signedIn =>
      SurgerySupabaseConfig.isConfigured &&
      Supabase.instance.client.auth.currentUser != null;

  Future<void> _subscriber(BuildContext context) async {
    if (!_signedIn) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AuthPage(isArabic: isArabic)),
      );
    }
    if (context.mounted && _signedIn) {
      _openDashboard(context, isGuest: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Theme(
        data: Theme.of(context).copyWith(
          textTheme: Theme.of(context).textTheme.apply(fontFamily: 'Tajawal'),
        ),
        child: Scaffold(
          body: Stack(
            children: [
              const _BlueBackground(),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          children: [
                            ContactUsButton(isArabic: isArabic),
                            const Spacer(),
                            InstallAppButtons(isArabic: isArabic),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: AnimatedBuilder(
                          animation: _entryAnimation,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final wide = constraints.maxWidth >= 760;
                              final designWidth = wide ? 1060.0 : 420.0;
                              final designHeight = wide ? 560.0 : 650.0;
                              return Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SizedBox(
                                    width: designWidth,
                                    height: designHeight,
                                    child: _GlassPanel(
                                      child: wide
                                          ? _buildWideLayout(context)
                                          : _buildCompactLayout(context),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          builder: (context, child) {
                            return Opacity(
                              opacity: _entryAnimation.value,
                              child: Transform.translate(
                                offset: Offset(
                                  0,
                                  20 * (1 - _entryAnimation.value),
                                ),
                                child: child,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(30),
      child: Row(
        children: [
          Expanded(flex: 4, child: _buildBrand(context)),
          const SizedBox(width: 34),
          Expanded(flex: 6, child: _buildModeChooser(compact: false)),
        ],
      ),
    );
  }

  Widget _buildCompactLayout(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      child: Column(
        children: [
          SizedBox(height: 214, child: _buildBrand(context, compact: true)),
          const SizedBox(height: 18),
          Expanded(child: _buildModeChooser(compact: true)),
        ],
      ),
    );
  }

  Widget _buildBrand(BuildContext context, {bool compact = false}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _SecretTapLogo(
          onUnlocked: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AdminPanelGate(isArabic: isArabic),
              ),
            );
            _loadPendingRequests();
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: compact ? 78 : 118,
                height: compact ? 78 : 118,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(compact ? 25 : 35),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.28),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF62D4FF).withValues(alpha: 0.35),
                      blurRadius: 36,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(compact ? 20 : 28),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              if (_pendingRequests > 0)
                PositionedDirectional(
                  top: -6,
                  end: -6,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53935),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Text(
                      _pendingRequests > 99 ? '99+' : '$_pendingRequests',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: compact ? 15 : 24),
        ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            colors: [Colors.white, Color(0xFF9BE3FF)],
          ).createShader(rect),
          child: const Text(
            'HospMaster',
            style: TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          tr('إدارة طبية بسيطة وآمنة', 'Simple and secure medical management'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
            fontSize: compact ? 15 : 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (!compact) ...[
          const SizedBox(height: 26),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _FeatureChip(
                icon: Icons.lock_outline_rounded,
                label: tr('آمن', 'Secure'),
              ),
              _FeatureChip(
                icon: Icons.cloud_sync_outlined,
                label: tr('مزامنة', 'Synced'),
              ),
              _FeatureChip(
                icon: Icons.devices_rounded,
                label: tr('على كل جهاز', 'Any device'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildModeChooser({required bool compact}) {
    final guest = _ModeCard(
      compact: compact,
      icon: Icons.explore_outlined,
      title: 'Guest Mode',
      subtitle: tr('تصفّح التطبيق مباشرة', 'Explore the app directly'),
      action: tr('دخول الضيف', 'Continue as guest'),
      onTap: () => _openDashboard(context, isGuest: true),
    );
    final subscriber = _ModeCard(
      compact: compact,
      icon: Icons.verified_user_outlined,
      title: 'Subscriber Mode',
      subtitle: tr(
        'الوصول إلى خدماتك وبياناتك',
        'Access your services and records',
      ),
      action: tr('تسجيل الدخول', 'Sign in'),
      featured: true,
      onTap: () => _subscriber(context),
    );

    return Container(
      padding: EdgeInsets.all(compact ? 14 : 22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr('اختر طريقة الدخول', 'Choose how to continue'),
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 20 : 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: compact ? 12 : 24),
          Expanded(
            child: compact
                ? Column(
                    children: [
                      Expanded(child: guest),
                      const SizedBox(height: 10),
                      Expanded(child: subscriber),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: guest),
                      const SizedBox(width: 16),
                      Expanded(child: subscriber),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFF62D4FF)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BlueBackground extends StatelessWidget {
  const _BlueBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF061B3A), Color(0xFF0B3E78), Color(0xFF1479B8)],
        ),
      ),
      child: Stack(
        children: [
          Positioned(top: -220, left: -140, child: _BlueGlow(size: 520)),
          Positioned(right: -180, bottom: -230, child: _BlueGlow(size: 600)),
        ],
      ),
    );
  }
}

class _BlueGlow extends StatelessWidget {
  const _BlueGlow({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [Color(0x4D53C6FF), Color(0x142D9CDB), Color(0x000B3E78)],
          stops: [0, 0.48, 1],
        ),
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: Colors.white.withValues(alpha: 0.17)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 34,
                offset: const Offset(0, 18),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _SecretTapLogo extends StatefulWidget {
  const _SecretTapLogo({required this.child, required this.onUnlocked});

  final Widget child;
  final VoidCallback onUnlocked;

  @override
  State<_SecretTapLogo> createState() => _SecretTapLogoState();
}

class _SecretTapLogoState extends State<_SecretTapLogo> {
  int _taps = 0;
  DateTime? _lastTap;

  void _onTap() {
    final now = DateTime.now();
    final last = _lastTap;
    _taps = last != null && now.difference(last) <= const Duration(seconds: 2)
        ? _taps + 1
        : 1;
    _lastTap = now;
    if (_taps >= 5) {
      _taps = 0;
      _lastTap = null;
      widget.onUnlocked();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: _onTap, child: widget.child);
  }
}

class _ModeCard extends StatefulWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.onTap,
    required this.compact,
    this.featured = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String action;
  final bool compact;
  final bool featured;
  final VoidCallback onTap;

  @override
  State<_ModeCard> createState() => _ModeCardState();
}

class _ModeCardState extends State<_ModeCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.featured ? const Color(0xFF62D4FF) : Colors.white;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
        decoration: BoxDecoration(
          color: widget.featured
              ? null
              : Colors.white.withValues(alpha: _hovered ? 0.13 : 0.08),
          gradient: widget.featured
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(
                      0xFF1FA2E6,
                    ).withValues(alpha: _hovered ? 0.6 : 0.48),
                    const Color(
                      0xFF0B5FA8,
                    ).withValues(alpha: _hovered ? 0.6 : 0.48),
                  ],
                )
              : null,
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: widget.featured
                ? color.withValues(alpha: 0.48)
                : Colors.white.withValues(alpha: 0.15),
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(22),
            child: Padding(
              padding: EdgeInsets.all(widget.compact ? 14 : 20),
              child: widget.compact
                  ? _buildCompactCard(color)
                  : _buildWideCard(color),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactCard(Color color) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(widget.icon, color: color, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                widget.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.58),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                widget.action,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Icon(Icons.arrow_forward_rounded, color: color, size: 20),
      ],
    );
  }

  Widget _buildWideCard(Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Icon(widget.icon, color: color, size: 28),
        ),
        const SizedBox(height: 28),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            widget.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          widget.subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 13,
            height: 1.5,
          ),
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: Text(
                widget.action,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_rounded, color: color, size: 20),
          ],
        ),
      ],
    );
  }
}
