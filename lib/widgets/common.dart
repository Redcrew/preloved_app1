import 'package:flutter/material.dart';

import '../theme.dart';

/// The Preloved logo: a leaf mark plus the wordmark.
class AppLogo extends StatelessWidget {
  final double size;
  final bool showWord;
  final bool onDark; // white version for the gradient login screen

  const AppLogo({super.key, this.size = 40, this.showWord = true, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: onDark ? null : kHeroGradient,
        color: onDark ? Colors.white.withValues(alpha: 0.2) : null,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(Icons.eco_rounded, color: Colors.white, size: size * 0.58),
    );
    if (!showWord) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.28),
        Text.rich(TextSpan(children: [
          TextSpan(
            text: 'preloved',
            style: TextStyle(
              fontSize: size * 0.6,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: onDark ? Colors.white : context.ink,
            ),
          ),
          TextSpan(
            text: '.',
            style: TextStyle(
                fontSize: size * 0.6, fontWeight: FontWeight.w900, color: kAccent),
          ),
        ])),
      ],
    );
  }
}

/// Friendly screen shown when a list is empty.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(color: context.tint, shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: context.brand),
            ),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted, height: 1.4)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shown when something could not be loaded.
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorState({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.cloud_off_rounded,
      title: 'Something went wrong',
      message: message,
      actionLabel: 'Try again',
      onAction: onRetry,
    );
  }
}

/// Gently pulsing wrapper used for loading placeholders.
class Pulse extends StatefulWidget {
  final Widget child;
  const Pulse({super.key, required this.child});

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1.0)
          .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBox({super.key, this.width, required this.height, this.radius = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.line,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Placeholder that looks like a listing card while items load.
class ListingCardSkeleton extends StatelessWidget {
  const ListingCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Pulse(
      child: Container(
        decoration: cardDecoration(context, radius: 22),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Container(color: context.line)),
            const Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 110, height: 14),
                  SizedBox(height: 8),
                  SkeletonBox(width: 70, height: 12),
                  SizedBox(height: 10),
                  SkeletonBox(width: 60, height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder that looks like a list row (messages, activity).
class TileSkeleton extends StatelessWidget {
  const TileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Pulse(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: cardDecoration(context, radius: 18),
        child: const Row(
          children: [
            SkeletonBox(width: 56, height: 56, radius: 16),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 140, height: 14),
                  SizedBox(height: 8),
                  SkeletonBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fades and slides a widget in when it first appears.
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int index;
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + (index % 10) * 45),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 18 * (1 - v)), child: child),
      ),
      child: child,
    );
  }
}
