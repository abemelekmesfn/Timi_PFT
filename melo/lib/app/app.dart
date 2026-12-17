import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/finance_provider.dart';

import '../core/constants/app_colors.dart';
import '../core/widgets/app_bottom_nav.dart';
import '../core/widgets/melo_motion.dart';

import '../features/auth/login_screen.dart';
import '../features/home/home_screen.dart';
import '../features/transactions/transactions_screen.dart';
import '../features/transactions/add_transaction_screen.dart';
import '../features/wallets/wallets_screen.dart';
import '../features/wallets/add_wallet_screen.dart';
import '../features/transfers/transfer_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/settings/settings_screen.dart';

import 'theme/app_theme.dart';

class MeloApp extends StatelessWidget {
  const MeloApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Melo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final Widget screen;
    if (auth.isInitializing) {
      screen = const _SplashView(key: ValueKey('splash'));
    } else if (!auth.isAuthenticated) {
      screen = const LoginScreen(key: ValueKey('login'));
    } else {
      screen = const MainShell(key: ValueKey('shell'));
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 420),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: slide,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1.0).animate(animation),
              child: child,
            ),
          ),
        );
      },
      child: screen,
    );
  }
}

class _SplashView extends StatefulWidget {
  const _SplashView({super.key});

  @override
  State<_SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<_SplashView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: Tween<double>(begin: 0.95, end: 1.05).animate(
                CurvedAnimation(
                  parent: _pulseController,
                  curve: Curves.easeInOut,
                ),
              ),
              child: Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primaryLight, AppColors.forestDeep],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.emeraldAccent.withAlpha(110),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withAlpha(120),
                      blurRadius: 30,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 38,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Melo',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Preparing your workspace...',
              style: TextStyle(
                color: Colors.white.withAlpha(140),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int _previousIndex = 0;
  bool _sheetOpen = false;
  late final AnimationController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 1.0,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<FinanceProvider>().loadAll();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });
    _tabController.forward(from: 0.0);
  }

  void _openAddTransaction() {
    Navigator.push(
      context,
      MeloPageRoute(builder: (_) => const AddTransactionScreen()),
    );
  }

  void _openTransfer() {
    Navigator.push(
      context,
      MeloPageRoute(builder: (_) => const TransferScreen()),
    );
  }

  void _openAddWallet() {
    Navigator.push(
      context,
      MeloPageRoute(builder: (_) => const AddWalletScreen()),
    );
  }

  Future<void> _pushFromSheet(
    BuildContext sheetContext,
    VoidCallback navigate,
  ) async {
    Navigator.pop(sheetContext);
    await Future<void>.delayed(const Duration(milliseconds: 85));
    if (mounted) {
      navigate();
    }
  }

  Future<void> _showQuickActionSheet() async {
    setState(() => _sheetOpen = true);

    await showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 260),
        reverseDuration: Duration(milliseconds: 180),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quick actions',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.4,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Record activity or move funds across wallets.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                _SheetActionCard(
                  icon: Icons.add_circle_outline_rounded,
                  title: 'Add transaction',
                  subtitle: 'Log an income or expense entry',
                  iconBg: AppColors.primary,
                  iconColor: Colors.white,
                  onTap: () =>
                      _pushFromSheet(sheetContext, _openAddTransaction),
                ),
                const SizedBox(height: 10),
                _SheetActionCard(
                  icon: Icons.swap_horiz_rounded,
                  title: 'Transfer money',
                  subtitle: 'Move balance between your wallets',
                  iconBg: AppColors.black,
                  iconColor: Colors.white,
                  onTap: () => _pushFromSheet(sheetContext, _openTransfer),
                ),
                const SizedBox(height: 10),
                _SheetActionCard(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Create wallet',
                  subtitle: 'Add a cash, bank, or mobile money wallet',
                  iconBg: AppColors.emeraldSoft,
                  iconColor: AppColors.primary,
                  onTap: () => _pushFromSheet(sheetContext, _openAddWallet),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (mounted) {
      setState(() => _sheetOpen = false);
    }
  }

  Widget _buildTabSlot({
    required int index,
    required Widget screen,
    required double t,
    required bool isAnimating,
    required double direction,
  }) {
    final isActive = index == _selectedIndex;
    final isOutgoing =
        isAnimating && index == _previousIndex && _previousIndex != _selectedIndex;
    final shouldShow = isActive || isOutgoing;

    double opacity = 1.0;
    double dxFraction = 0.0;
    double scale = 1.0;

    if (isAnimating) {
      if (isActive) {
        opacity = (t / 0.7).clamp(0.0, 1.0);
        dxFraction = 0.09 * direction * (1.0 - t);
        scale = 0.985 + (0.015 * t);
      } else if (isOutgoing) {
        opacity = (1.0 - t * 0.65).clamp(0.0, 1.0);
        dxFraction = -0.05 * direction * t;
        scale = 1.0 - (0.015 * t);
      }
    }

    return KeyedSubtree(
      key: ValueKey<int>(index),
      child: Offstage(
        offstage: !shouldShow,
        child: IgnorePointer(
          ignoring: !isActive,
          child: ExcludeSemantics(
            excluding: !isActive,
            child: FractionalTranslation(
              translation: Offset(dxFraction, 0),
              child: Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: shouldShow ? opacity : 1.0,
                  child: screen,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        onOpenActivity: () => _selectTab(1),
        onOpenWallets: () => _selectTab(2),
        onOpenAddTransaction: _openAddTransaction,
        onOpenTransfer: _openTransfer,
      ),
      const TransactionsScreen(),
      const WalletsScreen(),
      const ReportsScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) {
          final isAnimating = _tabController.isAnimating;
          final t = Curves.easeOutCubic.transform(_tabController.value);
          final direction = _selectedIndex >= _previousIndex ? 1.0 : -1.0;

          final orderedIndices = [
            for (var i = 0; i < screens.length; i++)
              if (i != _selectedIndex) i,
            _selectedIndex,
          ];

          return Stack(
            fit: StackFit.expand,
            children: orderedIndices
                .map(
                  (index) => _buildTabSlot(
                    index: index,
                    screen: screens[index],
                    t: t,
                    isAnimating: isAnimating,
                    direction: direction,
                  ),
                )
                .toList(),
          );
        },
      ),
      floatingActionButton: _selectedIndex == 4
          ? null
          : MeloPressable(
              onTap: _showQuickActionSheet,
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primary, AppColors.black],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.emeraldAccent.withAlpha(90),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.forestDeep.withAlpha(70),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedRotation(
                      turns: _sheetOpen ? 0.125 : 0.0,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutBack,
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'New',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
      ),
    );
  }
}

class _SheetActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconBg;
  final Color iconColor;
  final VoidCallback onTap;

  const _SheetActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconBg,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MeloPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
