import 'package:flutter/material.dart';

Future<T?> showRequestSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool enableDrag = false,
}) {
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
    backgroundColor: const Color(0xfffaf9f6),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
  );
}

class RequestSheetSkeleton extends StatelessWidget {
  const RequestSheetSkeleton({super.key, this.showAvatar = true});

  final bool showAvatar;

  Widget _bone(double height, {double? width, double radius = 10}) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFEEE9F2),
      borderRadius: BorderRadius.circular(radius),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading request details',
    liveRegion: true,
    child: ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: Alignment.centerLeft, child: _bone(14, width: 112)),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: _bone(28, width: 224, radius: 12),
          ),
          const SizedBox(height: 18),
          if (showAvatar) ...[
            Row(
              children: [
                _bone(40, width: 40, radius: 20),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _bone(14, width: 132),
                    const SizedBox(height: 6),
                    _bone(12, width: 72),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),
          ],
          for (var i = 0; i < 2; i++) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [_bone(14, width: 76), _bone(14, width: 124)],
            ),
            const SizedBox(height: 14),
          ],
          const SizedBox(height: 6),
          _bone(48, radius: 24),
        ],
      ),
    ),
  );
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
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontFamily: 'Nunito',
          fontSize: 22,
          height: 1.2,
          fontWeight: FontWeight.w800,
          color: Color(0xFF242326),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        message,
        style: const TextStyle(
          fontSize: 14,
          height: 1.4,
          color: Color(0xFF645E69),
        ),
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
