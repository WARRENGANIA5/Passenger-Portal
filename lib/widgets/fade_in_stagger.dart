import 'package:flutter/material.dart';

/// Fades + lifts a child in on first build, delayed by [index] * [step].
/// Mirrors the framer-motion stagger pattern (`delay: index * 0.05-0.1s`)
/// used across dashboard-style cards.
class FadeInStagger extends StatefulWidget {
  const FadeInStagger({
    super.key,
    required this.child,
    this.index = 0,
    this.step = const Duration(milliseconds: 70),
  });

  final Widget child;
  final int index;
  final Duration step;

  @override
  State<FadeInStagger> createState() => _FadeInStaggerState();
}

class _FadeInStaggerState extends State<FadeInStagger> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.step * widget.index, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
