import '../widgets/history_tile.dart';
import '../widgets/request_summary_header.dart';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../appointment_feed.dart';
import '../widgets/clinic_loader.dart';

const _paper = Color(0xFFFAF9F6);
const _ink = Color(0xFF242326);

const _lavender = Color(0xFFEEE7F5);

class MenteeHome extends StatefulWidget {
  const MenteeHome({
    super.key,
    required this.name,
    required this.watchFeed,
    this.openProfile,
    this.profileTab,
    required this.newRequest,
    this.openRoom,
    this.openHistory,
  });
  final Future<bool?> Function(BuildContext) newRequest;
  final void Function(AppointmentSummary)? openHistory;
  final void Function(String)? openRoom;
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
  bool get historyOnly => tab == 1;
  String get displayName => widget.name.isEmpty ? 'Mentee' : widget.name;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _paper,
    bottomNavigationBar: SafeArea(
      top: false,
      child: NavigationBar(
        backgroundColor: _paper,
        indicatorColor: _lavender,
        selectedIndex: tab,
        onDestinationSelected: (index) {
          if (index == 2 && widget.profileTab == null) {
            widget.openProfile?.call();
            return;
          }
          setState(() => tab = index);
          if (scroll.hasClients) scroll.jumpTo(0);
        },
        destinations: [
          for (final label in ['Home', 'History', 'Profile'])
            NavigationDestination(
              icon: SvgPicture.asset(
                'assets/mentee_home/${label.toLowerCase()}.svg',
                width: 22,
                height: 22,
              ),
              label: label,
            ),
        ],
      ),
    ),
    floatingActionButton: tab != 0
        ? null
        : SizedBox(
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
    body: IndexedStack(
      index: tab == 2 ? 1 : 0,
      children: [
        SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: StreamBuilder<AppointmentFeed>(
                stream: feed,
                builder: (context, snapshot) {
                  final active =
                      snapshot.data?.items
                          .where(
                            (a) =>
                                a.section == AppointmentSection.pending ||
                                a.section == AppointmentSection.active,
                          )
                          .toList() ??
                      [];
                  final history =
                      (snapshot.data
                          ?.section(AppointmentSection.history)
                          .toList()
                        ?..sort(compareHistory)) ??
                      const <AppointmentSummary>[];
                  return ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 90),
                    children: [
                      ...[
                        Row(
                          children: [
                            SvgPicture.asset(
                              'assets/mentee_home/brand.svg',
                              width: 40,
                              height: 40,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                displayName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: _ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 30),
                        RequestSummaryHeader(
                          historyOnly ? 'History' : 'Mentorship\nRequests',
                          snapshot.hasData && !snapshot.hasError
                              ? (historyOnly ? history.length : active.length)
                              : null,
                        ),
                        if (historyOnly)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text('Latest first'),
                            ),
                          ),
                      ],
                      const SizedBox(height: 20),
                      if (snapshot.hasError) ...[
                        const Text('Couldn’t load your appointments.'),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () =>
                                setState(() => feed = widget.watchFeed()),
                            child: const Text('Retry'),
                          ),
                        ),
                      ] else if (!snapshot.hasData)
                        const FeedSkeleton()
                      else ...[
                        if (!historyOnly) ...[
                          if (active.isEmpty) const Text('No active requests.'),
                          for (final item in active)
                            _RequestCard(item: item, openRoom: widget.openRoom),
                          const SizedBox(height: 18),
                          const Text(
                            'Recent history',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: _ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (history.isEmpty && historyOnly)
                          const EmptyHistory(),
                        if (history.isEmpty && !historyOnly)
                          const Text('No past sessions yet.'),
                        for (final item
                            in historyOnly ? history : history.take(3))
                          HistoryTile(
                            item,
                            onTap: widget.openHistory != null
                                ? () => widget.openHistory!(item)
                                : null,
                          ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        if (tab == 2) widget.profileTab!,
      ],
    ),
  );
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
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: item.isStar == true ? const Color(0xfff5efd0) : _lavender,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        onTap: openRoom == null ? null : () => openRoom!(item.id),
        title: Text(
          item.topic,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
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
    );
  }
}
