import '../widgets/clinic_navigation.dart';
import '../widgets/session_row_trailing.dart';
import '../widgets/confirmed_session_row.dart';
import '../widgets/history_tile.dart';
import '../widgets/request_summary_header.dart';

import 'package:flutter/material.dart';

import '../appointment_feed.dart';
import '../widgets/clinic_backdrop.dart';
import '../widgets/clinic_loader.dart';
import '../widgets/clinic_motion.dart';
import '../widgets/clinic_theme.dart';
import '../widgets/request_sheet.dart';

class MenteeHome extends StatefulWidget {
  const MenteeHome({
    super.key,
    required this.name,
    required this.watchFeed,
    this.openProfile,
    this.profileTab,
    required this.newRequest,
    this.openRoom,
    this.openPending,
    this.openHistory,
  });
  final Future<bool?> Function(BuildContext) newRequest;
  final void Function(AppointmentSummary)? openHistory;
  final ValueChanged<AppointmentSummary>? openRoom;
  final ValueChanged<String>? openPending;
  final String name;
  final Stream<AppointmentFeed> Function() watchFeed;
  final VoidCallback? openProfile;
  final Widget? profileTab;

  @override
  State<MenteeHome> createState() => _MenteeHomeState();
}

class _MenteeHomeState extends State<MenteeHome> {
  late Stream<AppointmentFeed> feed = widget.watchFeed();
  final scroll = ScrollController();
  int tab = 0;
  int tabDirection = 1;
  bool get historyOnly => tab == 1;
  String get displayName => widget.name.isEmpty ? 'Mentee' : widget.name;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return Scaffold(
    backgroundColor: c.canvas,
    bottomNavigationBar: ClinicNavigation(
      index: tab,
      onSelect: (index) {
        if (index == 2 && widget.profileTab == null) {
          widget.openProfile?.call();
          return;
        }
        if (index == tab) return;
        setState(() {
          tabDirection = index > tab ? 1 : -1;
          tab = index;
        });
        if (scroll.positions.length == 1) scroll.jumpTo(0);
      },
    ),
    floatingActionButton: IgnorePointer(
      ignoring: tab != 0,
      child: AnimatedOpacity(
        opacity: tab == 0 ? 1 : 0,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 190),
        curve: Curves.easeOutCubic,
        child: AnimatedScale(
          scale: tab == 0 ? 1 : 0.86,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 210),
          curve: Curves.easeOutCubic,
          child: SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: () async {
                final sent = await widget.newRequest(context);
                if (sent == true && mounted) {
                  setState(() => feed = widget.watchFeed());
                }
              },
              icon: Icon(Icons.add),
              label: Text('New request'),
            ),
          ),
        ),
      ),
    ),
    body: StreamBuilder<AppointmentFeed>(
      key: ValueKey(feed),
      stream: feed,
      builder: (context, snapshot) {
        final pending =
            snapshot.data?.section(AppointmentSection.pending) ??
            const <AppointmentSummary>[];
        final rooms =
            snapshot.data?.section(AppointmentSection.active) ??
            const <AppointmentSummary>[];
        final history =
            (snapshot.data?.section(AppointmentSection.history).toList()
              ?..sort(compareHistory)) ??
            const <AppointmentSummary>[];
        return ClinicTabStack(
          showSecondary: tab == 2,
          secondary: widget.profileTab,
          primary: ClinicBackdrop(
            footerDots: !historyOnly,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 90),
                    children: [
                      ...[
                        Row(
                          children: [
                            const ClinicBrandMark(size: 40),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                displayName,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: c.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 30),
                        RequestSummaryHeader(
                          historyOnly ? 'History' : 'Mentorship\nRequests',
                          snapshot.hasData && !snapshot.hasError
                              ? (historyOnly ? history.length : pending.length)
                              : null,
                        ),
                      ],
                      const SizedBox(height: 20),
                      ClinicDirectionalSwitch(
                        direction: tabDirection,
                        child: KeyedSubtree(
                          key: ValueKey(
                            '${historyOnly ? 'history' : 'home'}-${snapshot.hasError ? 'err' : !snapshot.hasData ? 'load' : 'data'}',
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (snapshot.hasError)
                                RequestSheetMessage(
                                  title: 'Couldn’t load your appointments',
                                  message:
                                      'Check your connection and try again.',
                                  primaryLabel: 'Try again',
                                  onPrimary: () => setState(
                                    () => feed = widget.watchFeed(),
                                  ),
                                )
                              else if (!snapshot.hasData)
                                const FeedSkeleton()
                              else ...[
                                if (!historyOnly) ...[
                                  if (pending.isEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 16,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.starSurface,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        'No pending requests yet.',
                                        style: TextStyle(color: c.ink),
                                      ),
                                    ),
                                  for (final item in pending)
                                    _RequestCard(
                                      item: item,
                                      openRoom: widget.openPending,
                                    ),
                                  const SizedBox(height: 18),
                                  Text(
                                    'Active rooms',
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: c.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  if (rooms.isEmpty)
                                    Text(
                                      'No active rooms.',
                                      style: TextStyle(color: c.inkMuted),
                                    ),
                                  for (final item in rooms)
                                    _RequestCard(
                                      item: item,
                                      openRoom: widget.openRoom == null
                                          ? null
                                          : (_) => widget.openRoom!(item),
                                    ),
                                ],
                                if (history.isEmpty && historyOnly)
                                  const EmptyHistory(),
                                if (historyOnly)
                                  for (final item in history)
                                    HistoryTile(
                                      item,
                                      onTap: widget.openHistory != null
                                          ? () => widget.openHistory!(item)
                                          : null,
                                    ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
  }
}

String _status(AppointmentStatus status) => switch (status) {
  AppointmentStatus.pending => 'Pending',
  AppointmentStatus.accepted => 'Mentor confirmed',
  AppointmentStatus.inProgress => 'In progress',
  AppointmentStatus.completed => 'Completed',
  AppointmentStatus.cancelled => 'Cancelled',
};

String _date(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatShortDate(date.toLocal());

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.item, required this.openRoom});
  final void Function(String)? openRoom;
  final AppointmentSummary item;
  @override
  Widget build(BuildContext context) {
    final when = item.scheduledAt?.toLocal();
    if (item.section == AppointmentSection.active) {
      return ConfirmedSessionRow(
        item,
        mentor: false,
        when: when == null
            ? 'ASAP'
            : '${_date(context, when)} · ${TimeOfDay.fromDateTime(when).format(context)}',
        onTap: openRoom == null ? null : () => openRoom!(item.id),
      );
    }
    final c = ClinicColors.of(context);
    final star = item.isStar == true;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: star ? c.starSurface : c.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: c.isDark && star
            ? BorderSide(color: c.starAccent.withValues(alpha: 0.28))
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        onTap: openRoom == null ? null : () => openRoom!(item.id),
        title: Text(
          item.topic,
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
        subtitle: Text(
          [
            _status(item.status),
            if (when != null)
              '${_date(context, when)} · ${TimeOfDay.fromDateTime(when).format(context)}'
            else
              'ASAP',
          ].join(' · '),
        ),
        trailing: SessionRowTrailing(star: item.isStar == true),
      ),
    );
  }
}
