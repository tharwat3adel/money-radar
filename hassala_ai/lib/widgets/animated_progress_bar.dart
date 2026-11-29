import 'package:flutter/material.dart';

/// شريط تقدّم متحرك بسلاسة — بيملى من 0 للقيمة الحالية بحركة ناعمة
/// (بدل ما يظهر فجأة). مستخدم في كارت الميزانية وفي أهداف التحويش.
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({super.key, required this.value, this.height = 10});
  final double value; // 0..1
  final double height;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: LinearProgressIndicator(
          value: v,
          minHeight: height,
          borderRadius: BorderRadius.circular(height / 2),
        ),
      ),
    );
  }
}

/// ظهور ناعم (شفافية + انزلاق خفيف لتحت) — مستخدم لكارت تنبيه معدل الحرق.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - v)),
          child: child,
        ),
      ),
    );
  }
}
