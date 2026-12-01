import '../widgets/history_tile.dart';
import 'session_history_page.dart';

import 'package:flutter_svg/flutter_svg.dart';

import 'session_room_page.dart';
import '../widgets/request_summary_header.dart';

import 'package:flutter/material.dart';

import '../appointment_feed.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_loader.dart';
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
  Future<void> open(AppointmentSummary item) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => item.status == AppointmentStatus.completed
            ? SessionHistoryPage(widget.repository, item.id, item.topic)
            : item.section == AppointmentSection.active ||
                  item.status == AppointmentStatus.cancelled
            ? SessionRoomPage(widget.repository, item.id)
            : MentorRequestPage(widget.repository, item),
      ),
    );
    if (mounted) setState(() => feed = widget.repository.watchFeed());
  }

  Widget card(AppointmentSummary item) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: item.isStar == true
          ? const Color(0xFFF5EFD0)
          : const Color(0xFFEEE7F5),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),
        onTap: () => open(item),
        title: Text(
          item.topic,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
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
              ? const TextStyle(color: Color(0xFF812D40))
              : null,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.isStar == true)
              const Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(Icons.star, size: 14),
                label: Text('STAR'),
                side: BorderSide.none,
                backgroundColor: Color(0xfff8d664),
              ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF9F6),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      backgroundColor: const Color(0xFFFAF9F6),
      indicatorColor: const Color(0xFFEEE7F5),
      onDestinationSelected: (i) {
        if (i == 2 && widget.profileTab == null) {
          widget.openProfile?.call();
        } else {
          setState(() => tab = i);
        }
      },
      destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Lobby'),
        NavigationDestination(icon: Icon(Icons.history), label: 'History'),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: 'Profile',
        ),
      ],
    ),
    body: IndexedStack(
      index: tab == 2 ? 1 : 0,
      children: [
        SafeArea(
          child: StreamBuilder<AppointmentFeed>(
            stream: feed,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () =>
                        setState(() => feed = widget.repository.watchFeed()),
                    child: const Text('Unable to load lobby · Retry'),
                  ),
                );
              }
              final data = snap.data;
              if (data == null) return const FeedSkeleton();
              final items = data.items
                  .where(
                    (i) => tab == 1
                        ? i.section == AppointmentSection.history
                        : i.section == AppointmentSection.requested ||
                              (!requested &&
                                  i.section == AppointmentSection.open),
                  )
                  .toList();
              if (tab == 1) items.sort(compareHistory);
              final active = data.section(AppointmentSection.active);
              return RefreshIndicator(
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
                          SvgPicture.asset(
                            'assets/mentee_home/brand.svg',
                            height: 36,
                            width: 36,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.name.trim().isEmpty
                                  ? 'Mentor'
                                  : widget.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      RequestSummaryHeader(
                        tab == 1 ? 'History' : 'Eligible\nRequests',
                        items.length,
                      ),
                      if (tab == 1)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text('Latest first'),
                          ),
                        ),
                    ],
                    if (tab == 0) ...[
                      const SizedBox(height: 12),
                      Material(
                        color: const Color(0xFFEEE7F5),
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
                                        minimumSize: const Size(0, 44),
                                        backgroundColor: requested == mine
                                            ? const Color(0xFF5B3F91)
                                            : Colors.transparent,
                                        foregroundColor: requested == mine
                                            ? Colors.white
                                            : const Color(0xFF574961),
                                      ),
                                      onPressed: () =>
                                          setState(() => requested = mine),
                                      child: Text(
                                        mine ? 'Requested you' : 'All requests',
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
                    if (items.isEmpty && tab == 1) const EmptyHistory(),
                    if (items.isEmpty && tab == 0)
                      const Text('No eligible requests right now.'),
                    ...items.map(
                      (item) => tab == 1
                          ? HistoryTile(
                              item,
                              mentor: true,
                              onTap: () => open(item),
                            )
                          : card(item),
                    ),
                    if (tab == 0) ...[
                      const Divider(height: 32, color: Color(0xFFE7E1EA)),
                      Text(
                        'Active rooms',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (active.isEmpty) const Text('No active rooms.'),
                      ...active.map(card),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
        if (tab == 2) widget.profileTab!,
      ],
    ),
  );
}
