import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme/app_theme.dart';
import '../constants/app_colors.dart';
import 'melo_motion.dart';

class BalanceCard extends StatefulWidget {
  final double balance;
  final int? walletCount;
  final VoidCallback? onAddTap;
  final VoidCallback? onTransferTap;
  final VoidCallback? onWalletsTap;

  const BalanceCard({
    super.key,
    required this.balance,
    this.walletCount,
    this.onAddTap,
    this.onTransferTap,
    this.onWalletsTap,
  });

  @override
  State<BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<BalanceCard>
    with SingleTickerProviderStateMixin {
  bool _hidden = false;
  late final AnimationController _privacyController;

  @override
  void initState() {
    super.initState();
    _privacyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _privacyController.dispose();
    super.dispose();
  }

  void _toggleHidden() {
    HapticFeedback.selectionClick();
    setState(() => _hidden = !_hidden);
    if (_hidden) {
      _privacyController.forward();
    } else {
      _privacyController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.forestDeep,
            AppColors.primary,
            AppColors.black,
          ],
          stops: [0.0, 0.52, 1.0],
        ),
        border: Border.all(
          color: AppColors.emeraldAccent.withAlpha(70),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.forestDeep.withAlpha(55),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _BalanceCardBackdropPainter()),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(18),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withAlpha(28),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.emeraldAccent,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'TOTAL BALANCE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      MeloPressable(
                        onTap: _toggleHidden,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _hidden
                                ? AppColors.emeraldAccent.withAlpha(65)
                                : Colors.white.withAlpha(16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _hidden
                                  ? AppColors.emeraldAccent.withAlpha(130)
                                  : Colors.white.withAlpha(24),
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            transitionBuilder: (child, anim) => ScaleTransition(
                              scale: anim,
                              child: FadeTransition(opacity: anim, child: child),
                            ),
                            child: Icon(
                              _hidden
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              key: ValueKey(_hidden),
                              color: _hidden ? Colors.white : Colors.white70,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 42,
                    width: double.infinity,
                    child: AnimatedBuilder(
                      animation: _privacyController,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: AnimatedCurrencyText(
                            amount: widget.balance,
                            style: AppTheme.monoStyle(
                              fontSize: 30,
                              color: Colors.white,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ),
                      ),
                      builder: (context, visibleBalanceChild) {
                        final t = Curves.easeInOutCubic.transform(
                          _privacyController.value,
                        );

                        final visibleOpacity = (1.0 - (t * 1.45)).clamp(
                          0.0,
                          1.0,
                        );
                        final visibleBlur = t * 8.0;
                        final visibleOffsetY = -8.0 * t;
                        final visibleScale = 1.0 - (0.04 * t);

                        final maskedOpacity = ((t - 0.15) / 0.85).clamp(
                          0.0,
                          1.0,
                        );
                        final maskedBlur = (1.0 - t) * 7.0;
                        final maskedOffsetY = 8.0 * (1.0 - t);
                        final maskedScale = 0.96 + (0.04 * t);

                        return Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            Visibility(
                              visible: visibleOpacity > 0.01,
                              maintainState: true,
                              maintainAnimation: true,
                              child: ExcludeSemantics(
                                excluding: _hidden,
                                child: Opacity(
                                  opacity: visibleOpacity,
                                  child: Transform.translate(
                                    offset: Offset(0, visibleOffsetY),
                                    child: Transform.scale(
                                      scale: visibleScale,
                                      alignment: Alignment.centerLeft,
                                      child: ImageFiltered(
                                        enabled: visibleBlur > 0.05,
                                        imageFilter: ImageFilter.blur(
                                          sigmaX: visibleBlur,
                                          sigmaY: visibleBlur,
                                        ),
                                        child: visibleBalanceChild,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Visibility(
                              visible: maskedOpacity > 0.01,
                              maintainState: true,
                              child: ExcludeSemantics(
                                excluding: !_hidden,
                                child: Opacity(
                                  opacity: maskedOpacity,
                                  child: Transform.translate(
                                    offset: Offset(0, maskedOffsetY),
                                    child: Transform.scale(
                                      scale: maskedScale,
                                      alignment: Alignment.centerLeft,
                                      child: ImageFiltered(
                                        enabled: maskedBlur > 0.05,
                                        imageFilter: ImageFilter.blur(
                                          sigmaX: maskedBlur,
                                          sigmaY: maskedBlur,
                                        ),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            'ETB ••••••',
                                            style: AppTheme.monoStyle(
                                              fontSize: 30,
                                              color: Colors.white,
                                              letterSpacing: 1.0,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.walletCount == null
                        ? 'Across all active wallets'
                        : 'Across ${widget.walletCount} ${widget.walletCount == 1 ? 'wallet' : 'wallets'}',
                    style: TextStyle(
                      color: Colors.white.withAlpha(170),
                      fontSize: 12.5,
                    ),
                  ),
                  if (widget.onAddTap != null ||
                      widget.onTransferTap != null ||
                      widget.onWalletsTap != null) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        if (widget.onAddTap != null)
                          Expanded(
                            child: _HeroActionChip(
                              icon: Icons.add_rounded,
                              label: 'Record',
                              filled: true,
                              onTap: widget.onAddTap!,
                            ),
                          ),
                        if (widget.onAddTap != null &&
                            widget.onTransferTap != null)
                          const SizedBox(width: 10),
                        if (widget.onTransferTap != null)
                          Expanded(
                            child: _HeroActionChip(
                              icon: Icons.swap_horiz_rounded,
                              label: 'Transfer',
                              onTap: widget.onTransferTap!,
                            ),
                          ),
                        if (widget.onWalletsTap != null) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: _HeroActionChip(
                              icon: Icons.account_balance_wallet_outlined,
                              label: 'Wallets',
                              onTap: widget.onWalletsTap!,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _HeroActionChip({
    required this.icon,
    required this.label,
    this.filled = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MeloPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
        decoration: BoxDecoration(
          color: filled ? Colors.white : Colors.white.withAlpha(18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: filled ? Colors.white : Colors.white.withAlpha(32),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: filled ? AppColors.black : Colors.white,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: filled ? AppColors.black : Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceCardBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withAlpha(16);

    final glowPaint = Paint()
      ..color = AppColors.emeraldAccent.withAlpha(42)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42);

    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.14),
      54,
      glowPaint,
    );

    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.16),
      68,
      ringPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.16),
      106,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
