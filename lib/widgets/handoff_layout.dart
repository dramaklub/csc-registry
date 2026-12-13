import 'package:flutter/material.dart';

import 'clinic_theme.dart';

class HandoffLayout extends StatelessWidget {
  const HandoffLayout({
    super.key,
    required this.status,
    required this.topic,
    required this.star,
    required this.children,
    required this.actions,
    this.compact = false,
  });
  final String status, topic;
  final bool star, compact;
  final List<Widget> children, actions;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
    children: [
      Flexible(
        fit: compact ? FlexFit.loose : FlexFit.tight,
        child: ListView(
          shrinkWrap: compact,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          children: [
            Text(
              status,
              style: TextStyle(
                color: ClinicColors.of(context).accentMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            HandoffTitle(topic, star: star),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
      if (actions.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < actions.length; index++) ...[
                if (index > 0) const SizedBox(height: 10),
                actions[index],
              ],
            ],
          ),
        ),
    ],
  );
}

class HandoffTitle extends StatelessWidget {
  const HandoffTitle(
    this.title, {
    super.key,
    required this.star,
    this.size = 28,
  });
  final String title;
  final double size;
  final bool star;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: size,
            height: 1.14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      if (star) ...[
        const SizedBox(width: 12),
        const Chip(
          label: Text(
            '★ STAR',
            style: TextStyle(
              color: Color(0xFF242326),
              fontWeight: FontWeight.w700,
            ),
          ),
          backgroundColor: Color(0xffffde59),
          side: BorderSide.none,
        ),
      ],
    ],
  );
}

enum _RowTone { standard, schedule, muted }

class HandoffRow extends StatelessWidget {
  const HandoffRow(this.label, this.value, {super.key})
    : _tone = _RowTone.standard;
  const HandoffRow.when(this.value, {super.key})
    : label = 'When',
      _tone = _RowTone.schedule;
  const HandoffRow.requested(this.value, {super.key})
    : label = 'Requested',
      _tone = _RowTone.muted;
  final String label;
  final Widget value;
  final _RowTone _tone;
  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    final highlighted = _tone == _RowTone.schedule;
    final muted = _tone == _RowTone.muted;
    final ink = highlighted ? c.accent : c.inkMuted;
    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            vertical: 12,
            horizontal: highlighted ? 12 : 0,
          ),
          decoration: highlighted
              ? BoxDecoration(
                  color: c.isDark ? c.surfaceSelected : c.surfaceCard,
                  borderRadius: BorderRadius.circular(14),
                )
              : null,
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  color: ink,
                  fontSize: muted ? 13 : 14,
                  fontWeight: highlighted ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: DefaultTextStyle.merge(
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: highlighted
                          ? 16
                          : muted
                          ? 13
                          : 14,
                      fontWeight: highlighted
                          ? FontWeight.w800
                          : muted
                          ? FontWeight.w500
                          : FontWeight.w600,
                      color: highlighted || muted ? ink : null,
                    ),
                    child: value,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!highlighted) const Divider(height: 1),
      ],
    );
  }
}
