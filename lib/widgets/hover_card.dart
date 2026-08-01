import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A rounded, shadowed surface that raises its shadow on hover (desktop/web)
/// per the design system's `--shadow-soft` -> `--shadow-card-hover` rule.
class HoverCard extends StatefulWidget {
  const HoverCard({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.borderRadius = AppRadii.card,
  });

  final Widget child;
  final EdgeInsets padding;
  final double borderRadius;

  @override
  State<HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<HoverCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        padding: widget.padding,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(color: AppColors.border),
          boxShadow: _hovering ? AppShadows.cardHover : AppShadows.soft,
        ),
        child: widget.child,
      ),
    );
  }
}
