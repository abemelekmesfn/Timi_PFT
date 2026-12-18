import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final double borderRadius;
  final bool elevated;
  final EdgeInsetsGeometry? padding;

  const AppLogo({
    super.key,
    this.size = 44,
    double? borderRadius,
    this.elevated = false,
    this.padding,
  }) : borderRadius = borderRadius ?? (size * 0.28);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: padding ?? EdgeInsets.all(size * 0.16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: elevated ? AppColors.emeraldBorder : AppColors.border,
          width: 1,
        ),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: AppColors.forestDeep.withAlpha(70),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Image.asset(
        'assets/icon/app_logo.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}
