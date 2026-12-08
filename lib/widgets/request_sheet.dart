import 'package:flutter/material.dart';

Future<T?> showRequestSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      builder: builder,
      useSafeArea: true,
      isScrollControlled: true,
      enableDrag: false,
      showDragHandle: true,
      constraints: BoxConstraints(
        maxWidth: 560,
        maxHeight: MediaQuery.sizeOf(context).height * .86,
      ),
      backgroundColor: const Color(0xfffaf9f6),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    );
