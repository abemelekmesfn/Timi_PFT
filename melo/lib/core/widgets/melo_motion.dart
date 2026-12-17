import 'package:flutter/material.dart';
import '../../app/theme/app_theme.dart';
import '../constants/app_colors.dart';
import '../utils/currency_formatter.dart';

/// Unified horizontal shared-axis + subtle depth page transition.
class MeloPageTransitionsBuilder extends PageTransitionsBuilder {
  const MeloPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 360);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);

  static Widget buildMeloTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final primary = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final secondary = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final enterSlide = Tween<Offset>(
      begin: const Offset(0.14, 0),
      end: Offset.zero,
    ).animate(primary);

    final enterFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animation,
        curve: const Interval(0.0, 0.72, curve: Curves.easeOut),
        reverseCurve: const Interval(0.25, 1.0, curve: Curves.easeIn),
      ),
    );

    final enterScale = Tween<double>(begin: 0.985, end: 1.0).animate(primary);

    final exitSlide = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.07, 0),
    ).animate(secondary);

    final exitScale = Tween<double>(begin: 1.0, end: 0.97).animate(secondary);

    return SlideTransition(
      position: exitSlide,
      child: ScaleTransition(
        scale: exitScale,
        child: AnimatedBuilder(
          animation: secondary,
          builder: (context, innerChild) {
            final scrimAlpha = (secondary.value * 28).round();
            if (scrimAlpha == 0) return innerChild!;
            return Stack(
              fit: StackFit.passthrough,
              children: [
                innerChild!,
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(color: Colors.black.withAlpha(scrimAlpha)),
                  ),
                ),
              ],
            );
          },
          child: FadeTransition(
            opacity: enterFade,
            child: SlideTransition(
              position: enterSlide,
              child: ScaleTransition(scale: enterScale, child: child),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return buildMeloTransition(context, animation, secondaryAnimation, child);
  }
}

/// Smooth synchronized shared-axis route transition for Melo screens.
class MeloPageRoute<T> extends PageRouteBuilder<T> {
  MeloPageRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: const Duration(milliseconds: 360),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) =>
            builder(context),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return MeloPageTransitionsBuilder.buildMeloTransition(
            context,
            animation,
            secondaryAnimation,
            child,
          );
        },
      );
}

/// Staggered entrance animation (fade + upward slide) for cards and sections.
class MeloReveal extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final double offsetY;

  const MeloReveal({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 10,
  });

  @override
  State<MeloReveal> createState() => _MeloRevealState();
}

class _MeloRevealState extends State<MeloReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _opacity = curved;
    _slide = Tween<Offset>(
      begin: Offset(0, widget.offsetY / 100),
      end: Offset.zero,
    ).animate(curved);

    if (widget.delayMs == 0) {
      _controller.forward();
    } else {
      Future.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// Tactile press scale micro-interaction for cards and buttons.
class MeloPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;

  const MeloPressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.975,
  });

  @override
  State<MeloPressable> createState() => _MeloPressableState();
}

class _MeloPressableState extends State<MeloPressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = false),
      onTapCancel: widget.onTap == null
          ? null
          : () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Smoothly interpolates numeric currency values when balances update.
class AnimatedCurrencyText extends StatelessWidget {
  final double amount;
  final TextStyle? style;
  final String prefix;
  final Duration duration;

  const AnimatedCurrencyText({
    super.key,
    required this.amount,
    this.style,
    this.prefix = '',
    this.duration = const Duration(milliseconds: 650),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: amount),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(
          '$prefix${CurrencyFormatter.format(value)}',
          style: style ?? AppTheme.monoStyle(),
        );
      },
    );
  }
}

/// Rotating refresh icon while loading is active.
class AnimatedSyncIcon extends StatefulWidget {
  final bool spinning;
  final Color color;
  final double size;

  const AnimatedSyncIcon({
    super.key,
    required this.spinning,
    this.color = AppColors.textPrimary,
    this.size = 22,
  });

  @override
  State<AnimatedSyncIcon> createState() => _AnimatedSyncIconState();
}

class _AnimatedSyncIconState extends State<AnimatedSyncIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.spinning) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant AnimatedSyncIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.spinning && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.spinning && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: Icon(Icons.sync_rounded, color: widget.color, size: widget.size),
    );
  }
}

/// Subtle animated loading skeleton box in off-white & soft forest tint.
class MeloShimmerBox extends StatefulWidget {
  final double height;
  final double? width;
  final double borderRadius;

  const MeloShimmerBox({
    super.key,
    required this.height,
    this.width,
    this.borderRadius = 18,
  });

  @override
  State<MeloShimmerBox> createState() => _MeloShimmerBoxState();
}

class _MeloShimmerBoxState extends State<MeloShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          AppColors.surfaceMuted,
          AppColors.emeraldSoft,
          _controller.value,
        );
        return Container(
          height: widget.height,
          width: widget.width ?? double.infinity,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(color: AppColors.border),
          ),
        );
      },
    );
  }
}
