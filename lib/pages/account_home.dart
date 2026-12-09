import '../session_notifications.dart';
import '../request_push.dart';
import 'mentor_request_page.dart';

import 'package:flutter/services.dart';

import '../appointment_feed.dart';
import 'session_history_page.dart';
import 'my_profile_page.dart';
import 'session_room_page.dart';
import 'mentor_lobby.dart';
import 'request_topic_page.dart';
import '../widgets/clinic_feedback.dart';

import 'package:flutter/material.dart';

import '../clinic_client.dart';
import '../appointment_repository.dart';
import '../widgets/clinic_loader.dart';
import '../widgets/clinic_motion.dart';
import 'mentee_home.dart';
import 'role_setup.dart';

class AccountHome extends StatefulWidget {
  const AccountHome({super.key});
  @override
  State<AccountHome> createState() => _AccountHomeState();
}

class _AccountHomeState extends State<AccountHome> {
  late Future<Map<String, dynamic>> profile;
  RequestDraft draft = RequestDraft();
  String? updatedName;
  bool signingOut = false;
  final push = RequestPush();
  @override
  void initState() {
    super.initState();
    load();
    if (SessionNotifications.supported) {
      SessionNotifications.channel.setMethodCallHandler((call) async {
        if (call.method == 'openRoom') {
          openNotification(call.arguments as String);
        }
      });
      readNotification();
      push.start(db.auth.currentUser!.id, openRequest, (text) {
        if (mounted && !signingOut) {
          showClinicToast(context, text, kind: ToastKind.notice);
        }
      });
    }
  }

  Future<void> readNotification() async {
    try {
      final id = await SessionNotifications.channel.invokeMethod<String>(
        'pendingRoom',
      );
      if (id != null) openNotification(id);
    } on MissingPluginException {
      return;
    }
  }

  Future<void> openRequest(String id) async {
    final repo = AppointmentRepository(db);
    try {
      final feed = await repo.loadFeed();
      if (!mounted || signingOut) return;
      final item = feed.items.where((r) => r.id == id).firstOrNull;
      if (item == null) {
        showClinicToast(context, 'This request is no longer available.');
      } else if (item.section == AppointmentSection.requested ||
          item.section == AppointmentSection.open) {
        await showMentorRequest(context, repo, item);
      } else {
        openNotification(id);
      }
    } catch (_) {
      if (mounted) {
        showClinicToast(
          context,
          'Could not open this request. Check your connection.',
        );
      }
    }
  }

  void openNotification(String id) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !signingOut && db.auth.currentUser != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SessionRoomPage(AppointmentRepository(db), id),
          ),
        );
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    push.dispose();
    if (SessionNotifications.supported) {
      SessionNotifications.channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  void load() {
    profile = db
        .from('users')
        .select()
        .eq('id', db.auth.currentUser!.id)
        .single();
  }

  Widget profileTab(String role) => MyProfilePage(
    role,
    signOut: signOut,
    onSaved: (p) => setState(() => updatedName = p.name),
  );
  Future<void> signOut() async {
    if (signingOut) return;
    final confirmed = await confirmClinicAction(
      context,
      title: 'Sign out of The Registry?',
      message: 'You’ll return to the login screen on this device.',
      dismissLabel: 'Stay signed in',
      confirmLabel: 'Sign out',
    );
    if (!mounted || !confirmed || signingOut) return;
    setState(() => signingOut = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 550));
      await push.unregister();
      await db.auth.signOut();
      await SessionNotifications.sync([]);
    } catch (_) {
      if (mounted) {
        setState(() => signingOut = false);
        showClinicToast(context, 'Unable to sign out. Please retry.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: profile,
    builder: (context, snapshot) =>
        ClinicReveal(expand: true, child: _buildScreen(context, snapshot)),
  );

  Widget _buildScreen(
    BuildContext context,
    AsyncSnapshot<Map<String, dynamic>> snapshot,
  ) {
      if (signingOut) {
        return const ClinicTransition(
          'Logging you out…',
          key: ValueKey('signing-out'),
          subtitle: 'Clearing your session safely',
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const ClinicTransition(
          'Logging you in…',
          key: ValueKey('signing-in'),
          subtitle: 'Loading your profile and rooms',
        );
      }
      final user = snapshot.data;
      if (user != null && user['role'] == null) {
        return RoleSetup(
          key: const ValueKey('role-setup'),
          onSignOut: signOut,
          onComplete: () => setState(load),
        );
      }
      if (user?['role'] == 'mentor') {
        return MentorLobby(
          key: const ValueKey('mentor-lobby'),
          name:
              updatedName ??
              [
                user!['first_name'],
                user['last_name'],
              ].whereType<String>().join(' ').trim(),
          repository: AppointmentRepository(db),
          profileTab: profileTab('mentor'),
        );
      }
      if (user?['role'] == 'mentee') {
        return MenteeHome(
          key: const ValueKey('mentee-home'),
          openHistory: (item) => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => item.status == AppointmentStatus.cancelled
                  ? SessionRoomPage(AppointmentRepository(db), item.id)
                  : SessionHistoryPage(
                      AppointmentRepository(db),
                      item.id,
                      item.topic,
                    ),
            ),
          ),
          openPending: (id) =>
              showMenteeRequest(context, AppointmentRepository(db), id),
          openRoom: (item) => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SessionRoomPage(AppointmentRepository(db), item.id, initialRoom: item),
            ),
          ),
          name:
              updatedName ??
              [user!['first_name'], user['last_name']]
                  .whereType<String>()
                  .map((name) => name.trim())
                  .where((name) => name.isNotEmpty)
                  .join(' '),
          newRequest: (context) async {
            final sent = await Navigator.push<String>(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    RequestTopicPage(AppointmentRepository(db), draft),
              ),
            );
            if (sent == null) return false;
            draft = RequestDraft();
            if (context.mounted) {
              await showMenteeRequest(context, AppointmentRepository(db), sent);
            }
            return true;
          },
          watchFeed: AppointmentRepository(db).watchFeed,
          profileTab: profileTab('mentee'),
        );
      }
      return Scaffold(
        key: const ValueKey('fallback-account'),
        appBar: AppBar(
          title: Text(
            user?['role'] == 'mentor' ? 'Mentor lobby' : 'My appointments',
          ),
          actions: [
            IconButton(
              onPressed: signOut,
              icon: const Icon(Icons.logout),
              tooltip: 'Sign out',
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: snapshot.hasError
              ? Column(
                  children: [
                    const Text('Unable to load your profile.'),
                    TextButton(
                      onPressed: () => setState(load),
                      child: const Text('Retry'),
                    ),
                  ],
                )
              : user == null
              ? const Center(child: ClinicLoader())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${user['first_name']}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 16),
                    Text('Account role: ${user['role']}'),
                    const SizedBox(height: 16),
                    const Text(
                      'Your account is connected. Appointment screens are the next development step.',
                    ),
                  ],
                ),
        ),
      );
  }
}
