import 'package:flutter/material.dart';

/// Shared-Axis horizontal glide + fade (Style 1) applied uniformly to all
/// pushed routes across the app. Collapses cleanly under reduced motion.
class ClinicPageTransitionsBuilder extends PageTransitionsBuilder {
  const ClinicPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final enterSlide = Tween<Offset>(
      begin: const Offset(0.08, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

    final enterFade = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.0, 0.82, curve: Curves.easeOut),
    );

    final exitSlide =
        Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.04, 0),
        ).animate(
          CurvedAnimation(
            parent: secondaryAnimation,
            curve: Curves.easeOutCubic,
          ),
        );

    final exitFade =
        Tween<double>(begin: 1.0, end: 0.92).animate(
          CurvedAnimation(
            parent: secondaryAnimation,
            curve: Curves.easeOutCubic,
          ),
        );

    return SlideTransition(
      position: exitSlide,
      child: FadeTransition(
        opacity: exitFade,
        child: FadeTransition(
          opacity: enterFade,
          child: SlideTransition(position: enterSlide, child: child),
        ),
      ),
    );
  }
}

/// Directional horizontal glide + fade for switching tabs or segmented views.
class ClinicDirectionalSwitch extends StatelessWidget {
  const ClinicDirectionalSwitch({
    super.key,
    required this.direction,
    required this.child,
    this.expand = false,
  });

  /// Positive glides incoming content from the right; negative from the left.
  final int direction;
  final Widget child;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = reduced
        ? Duration.zero
        : const Duration(milliseconds: 230);
    return AnimatedSwitcher(
      duration: duration,
      reverseDuration: reduced
          ? Duration.zero
          : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: expand ? StackFit.expand : StackFit.loose,
        alignment: expand ? Alignment.center : Alignment.topCenter,
        children: [...previousChildren, ?currentChild],
      ),
      transitionBuilder: (widget, animation) {
        if (reduced) return widget;
        final isIncoming = widget.key == child.key;
        final sign = direction >= 0 ? 1.0 : -1.0;
        final begin = Offset(isIncoming ? sign * 0.05 : -sign * 0.03, 0);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: begin,
              end: Offset.zero,
            ).animate(animation),
            child: widget,
          ),
        );
      },
      child: child,
    );
  }
}

/// Keeps primary (Home/History) and secondary (Profile) views mounted across
/// tab switches while gliding horizontally between them. Preserves scroll
/// controllers, stream subscriptions, and loaded profile state.
class ClinicTabStack extends StatefulWidget {
  const ClinicTabStack({
    super.key,
    required this.showSecondary,
    required this.primary,
    this.secondary,
  });

  final bool showSecondary;
  final Widget primary;
  final Widget? secondary;

  @override
  State<ClinicTabStack> createState() => _ClinicTabStackState();
}

class _ClinicTabStackState extends State<ClinicTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: widget.showSecondary ? 1.0 : 0.0,
    duration: const Duration(milliseconds: 240),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late bool _secondaryMounted = widget.showSecondary;

  @override
  void didUpdateWidget(covariant ClinicTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showSecondary) _secondaryMounted = true;
    if (oldWidget.showSecondary != widget.showSecondary) {
      final reduced = MediaQuery.disableAnimationsOf(context);
      if (reduced) {
        _controller.value = widget.showSecondary ? 1.0 : 0.0;
      } else if (widget.showSecondary) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, _) {
      final t = Curves.easeOutCubic.transform(_controller.value);
      final primaryOffstage = _controller.value >= 1.0;
      final secondaryOffstage = _controller.value <= 0.0;
      return Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: primaryOffstage,
            child: TickerMode(
              enabled: !primaryOffstage,
              child: IgnorePointer(
                ignoring: widget.showSecondary,
                child: FractionalTranslation(
                  translation: Offset(-0.05 * t, 0),
                  child: Opacity(
                    opacity: (1.0 - t).clamp(0.0, 1.0),
                    child: widget.primary,
                  ),
                ),
              ),
            ),
          ),
          if (_secondaryMounted && widget.secondary != null)
            Offstage(
              offstage: secondaryOffstage,
              child: TickerMode(
                enabled: !secondaryOffstage,
                child: IgnorePointer(
                  ignoring: !widget.showSecondary,
                  child: FractionalTranslation(
                    translation: Offset(0.05 * (1.0 - t), 0),
                    child: Opacity(
                      opacity: t.clamp(0.0, 1.0),
                      child: widget.secondary!,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Soft fade + gentle settle when swapping loading states to loaded content.
class ClinicReveal extends StatelessWidget {
  const ClinicReveal({
    super.key,
    required this.child,
    this.animateSize = false,
    this.expand = false,
  });

  final Widget child;
  final bool animateSize;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = reduced
        ? Duration.zero
        : const Duration(milliseconds: 220);

    final switcher = AnimatedSwitcher(
      duration: duration,
      reverseDuration: reduced
          ? Duration.zero
          : const Duration(milliseconds: 160),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: expand ? StackFit.expand : StackFit.loose,
        alignment: expand ? Alignment.center : Alignment.topCenter,
        children: [...previousChildren, ?currentChild],
      ),
      transitionBuilder: (widget, animation) {
        if (reduced) return widget;
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.025),
              end: Offset.zero,
            ).animate(animation),
            child: widget,
          ),
        );
      },
      child: child,
    );

    if (!animateSize) return switcher;
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: switcher,
    );
  }
}
