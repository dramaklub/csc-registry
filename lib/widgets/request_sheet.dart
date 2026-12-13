import 'package:flutter/material.dart';

import 'clinic_theme.dart';

Future<T?> showRequestSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool enableDrag = false,
}) {
  final c = ClinicColors.of(context);
  final reduced = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<T>(
    context: context,
    builder: builder,
    useSafeArea: true,
    isScrollControlled: true,
    enableDrag: enableDrag,
    showDragHandle: true,
    sheetAnimationStyle: AnimationStyle(
      duration: reduced ? Duration.zero : const Duration(milliseconds: 280),
      reverseDuration: reduced
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ),
    constraints: BoxConstraints(
      maxWidth: 560,
      maxHeight: MediaQuery.sizeOf(context).height * .88,
    ),
    backgroundColor: c.canvas,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
  );
}

class RequestSheetSkeleton extends StatelessWidget {
  const RequestSheetSkeleton({super.key, this.showAvatar = true});

  final bool showAvatar;

  Widget _bone(Color color, double height, {double? width, double radius = 10}) =>
      Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final bone = ClinicColors.of(context).skeletonBone;
    return Semantics(
      label: 'Loading request details',
      liveRegion: true,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: _bone(bone, 14, width: 112),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: _bone(bone, 28, width: 224, radius: 12),
            ),
            const SizedBox(height: 18),
            if (showAvatar) ...[
              Row(
                children: [
                  _bone(bone, 40, width: 40, radius: 20),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _bone(bone, 14, width: 132),
                      const SizedBox(height: 6),
                      _bone(bone, 12, width: 72),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
            for (var i = 0; i < 2; i++) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _bone(bone, 14, width: 76),
                  _bone(bone, 14, width: 124),
                ],
              ),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 6),
            _bone(bone, 48, radius: 24),
          ],
        ),
      ),
    );
  }
}

class RequestSheetMessage extends StatelessWidget {
  const RequestSheetMessage({
    super.key,
    required this.title,
    required this.message,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String message;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 22,
            height: 1.2,
            fontWeight: FontWeight.w800,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          style: TextStyle(fontSize: 14, height: 1.4, color: c.inkMuted),
        ),
        if (primaryLabel != null && onPrimary != null) ...[
          const SizedBox(height: 18),
          FilledButton(onPressed: onPrimary, child: Text(primaryLabel!)),
        ],
        if (secondaryLabel != null && onSecondary != null) ...[
          SizedBox(height: primaryLabel != null && onPrimary != null ? 10 : 18),
          OutlinedButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
        ],
      ],
    );
  }
}
