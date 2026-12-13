import '../widgets/clinic_navigation.dart';
import '../widgets/session_row_trailing.dart';
import '../widgets/confirmed_session_row.dart';
import '../widgets/history_tile.dart';
import 'session_history_page.dart';

import 'session_room_page.dart';
import '../widgets/request_summary_header.dart';

import 'package:flutter/material.dart';

import '../appointment_feed.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_backdrop.dart';
import '../widgets/clinic_loader.dart';
import '../widgets/clinic_motion.dart';
import '../widgets/clinic_theme.dart';
import '../widgets/request_sheet.dart';
import 'mentor_request_page.dart';

class MentorLobby extends StatefulWidget {
  const MentorLobby({
    super.key,
    required this.name,

    required this.repository,
    this.openProfile,
    this.profileTab,
  });

  final String name;
  final AppointmentRepository repository;
  final VoidCallback? openProfile;
  final Widget? profileTab;
  @override
  State<MentorLobby> createState() => _MentorLobbyState();
}

class _MentorLobbyState extends State<MentorLobby> {
  late Stream<AppointmentFeed> feed = widget.repository.watchFeed();
  bool requested = false;
  int tab = 0;
  int tabDirection = 1;
  Future<void> open(AppointmentSummary item) async {
    if (item.section == AppointmentSection.open || item.section == AppointmentSection.requested) {
      await showMentorRequest(context, widget.repository, item);
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => item.status == AppointmentStatus.completed
            ? SessionHistoryPage(
                widget.repository,
                item.id,
                item.topic,
                mentor: true,
              )
            : SessionRoomPage(widget.repository, item.id, initialRoom: item),
      ),
    );
    if (mounted) setState(() => feed = widget.repository.watchFeed());
  }

  Widget card(ClinicColors c, AppointmentSummary item) {
    final star = item.isStar == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: star ? c.starSurface : c.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: c.isDark && star
              ? BorderSide(color: c.starAccent.withValues(alpha: 0.28))
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 10,
          ),
          onTap: () => open(item),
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
              if (item.status == AppointmentStatus.completed)
                item.feedbackSubmitted
                    ? 'Feedback received'
                    : 'Awaiting feedback',
              if (item.status == AppointmentStatus.cancelled) 'Cancelled',
              if (item.menteeName.trim().isNotEmpty) item.menteeName.trim(),
              clinicTime(
                context,
                item.section == AppointmentSection.history
                    ? (item.scheduledAt ?? item.createdAt)
                    : item.scheduledAt,
              ),
            ].join(' · '),
            style: item.status == AppointmentStatus.cancelled
                ? TextStyle(color: c.dangerInk)
                : null,
          ),
          trailing: SessionRowTrailing(star: star),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ClinicColors.of(context);
    return Scaffold(
      backgroundColor: c.canvas,
    bottomNavigationBar: ClinicNavigation(
      index: tab,
      mentor: true,
      onSelect: (i) {
        if (i == 2 && widget.profileTab == null) {
          widget.openProfile?.call();
        } else if (i != tab) {
          setState(() {
            tabDirection = i > tab ? 1 : -1;
            tab = i;
          });
        }
      },
    ),
    body: StreamBuilder<AppointmentFeed>(
      key: ValueKey(feed),
      stream: feed,
      builder: (context, snap) {
        final data = snap.data;
        final items = data == null
            ? const <AppointmentSummary>[]
            : data.items
                  .where(
                    (i) => tab == 1
                        ? i.section == AppointmentSection.history
                        : i.section == AppointmentSection.requested ||
                              (!requested &&
                                  i.section == AppointmentSection.open),
                  )
                  .toList();
        if (tab == 1 && data != null) items.sort(compareHistory);
        final active =
            data?.section(AppointmentSection.active) ??
            const <AppointmentSummary>[];
        return ClinicTabStack(
          showSecondary: tab == 2,
          secondary: widget.profileTab,
          primary: ClinicBackdrop(
            footerDots: tab == 0,
            child: SafeArea(
              child: RefreshIndicator(
                onRefresh: () async {
                  final result = widget.repository.loadFeed();
                  setState(
                    () => feed = () async* {
                      yield await result;
                      yield* widget.repository.watchFeed();
                    }(),
                  );
                  try {
                    await result;
                  } catch (_) {
                    /* StreamBuilder exposes retry. */
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  children: [
                    ...[
                      Row(
                        children: [
                          const ClinicBrandMark(size: 36),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.name.trim().isEmpty
                                  ? 'Mentor'
                                  : widget.name,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      RequestSummaryHeader(
                        tab == 1 ? 'History' : 'Eligible\nRequests',
                        data != null && !snap.hasError ? items.length : null,
                      ),
                    ],
                    ClinicDirectionalSwitch(
                      direction: tabDirection,
                      child: KeyedSubtree(
                        key: ValueKey(
                          'lobby-$tab-${requested ? 'req' : 'all'}-${snap.hasError ? 'err' : data == null ? 'load' : 'data'}',
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (snap.hasError) ...[
                              const SizedBox(height: 20),
                              RequestSheetMessage(
                                title: 'Couldn’t load the lobby',
                                message:
                                    'Check your connection and try again.',
                                primaryLabel: 'Try again',
                                onPrimary: () => setState(
                                  () => feed = widget.repository.watchFeed(),
                                ),
                              ),
                            ] else if (data == null) ...[
                              const SizedBox(height: 16),
                              const FeedSkeleton(),
                            ] else ...[
                              if (tab == 0) ...[
                                const SizedBox(height: 12),
                                Material(
                                  color: c.surfaceCard,
                                  borderRadius: BorderRadius.circular(28),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Row(
                                      children: [
                                        for (final mine in [false, true])
                                          Expanded(
                                            child: Semantics(
                                              selected: requested == mine,
                                              child: TextButton(
                                                style: TextButton.styleFrom(
                                                  minimumSize: const Size(
                                                    0,
                                                    44,
                                                  ),
                                                  backgroundColor:
                                                      requested == mine
                                                      ? c.accent
                                                      : Colors.transparent,
                                                  foregroundColor:
                                                      requested == mine
                                                      ? c.onAccent
                                                      : (c.isDark
                                                            ? c.inkMuted
                                                            : const Color(
                                                                0xFF574961,
                                                              )),
                                                ),
                                                onPressed: () {
                                                  if (requested == mine) return;
                                                  setState(() {
                                                    tabDirection = mine ? 1 : -1;
                                                    requested = mine;
                                                  });
                                                },
                                                child: Text(
                                                  mine
                                                      ? 'Requested you'
                                                      : 'All requests',
                                                  textAlign: TextAlign.center,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              if (items.isEmpty && tab == 1)
                                const EmptyHistory(),
                              if (items.isEmpty && tab == 0)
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
                                    requested
                                        ? 'No requests specifically for you yet.'
                                        : 'No eligible requests yet.',
                                    style: TextStyle(color: c.ink),
                                  ),
                                ),
                              ...items.map(
                                (item) => tab == 1
                                    ? HistoryTile(
                                        item,
                                        mentor: true,
                                        onTap: () => open(item),
                                      )
                                    : card(c, item),
                              ),
                              if (tab == 0) ...[
                                Divider(height: 32, color: c.divider),
                                Text(
                                  'Active rooms',
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (active.isEmpty)
                                  Text(
                                    'No active rooms.',
                                    style: TextStyle(color: c.inkMuted),
                                  ),
                                ...active.map(
                                  (item) => ConfirmedSessionRow(
                                    item,
                                    mentor: true,
                                    when: clinicTime(context, item.scheduledAt),
                                    onTap: () => open(item),
                                  ),
                                ),
                              ],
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
        );
      },
    ),
  );
  }
}
