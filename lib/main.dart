import 'widgets/clinic_feedback.dart';
import 'widgets/clinic_connection.dart';
import 'widgets/clinic_theme.dart';

import 'package:flutter/material.dart';

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'clinic_client.dart';
import 'pages/auth/auth_screen.dart';
import 'pages/account_home.dart';
import 'pages/auth/reset_password_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadClinicThemeMode();
  await Supabase.initialize(url: clinicUrl, anonKey: clinicPublishableKey);
  runApp(const ClinicApp());
}

class ClinicApp extends StatelessWidget {
  const ClinicApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: clinicThemeMode,
    builder: (_, mode, _) => MaterialApp(
      title: 'The Registry',
      debugShowCheckedModeBanner: false,
      theme: buildClinicTheme(Brightness.light),
      darkTheme: buildClinicTheme(Brightness.dark),
      themeMode: mode,
      home: const _AuthGate(),
      builder: (_, child) => ClinicConnection(child: child!),
    ),
  );
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();
  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  final auth = Supabase.instance.client.auth;
  late final StreamSubscription<AuthState> subscription;
  String? recoveringUser;

  @override
  void initState() {
    super.initState();
    subscription = auth.onAuthStateChange.listen(
      (state) {
        if (!mounted) return;
        setState(() {
          if (state.event == AuthChangeEvent.passwordRecovery) {
            recoveringUser = state.session?.user.id;
          } else if (state.session?.user.id != recoveringUser) {
            recoveringUser = null;
          }
        });
      },
      onError: (Object error) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          showClinicToast(
            context,
            'Could not verify your sign-in. Check your connection and try again.',
          );
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      },
    );
  }

  @override
  void dispose() {
    subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;
    if (user == null) return const AuthScreen();
    if (user.id == recoveringUser) {
      return ResetPasswordPage(
        key: ValueKey(user.id),
        save: (password) async {
          await auth.updateUser(UserAttributes(password: password));
        },
        onSaved: () {
          showClinicToast(
            context,
            'Password updated.',
            kind: ToastKind.success,
          );
          setState(() => recoveringUser = null);
        },
      );
    }
    return AccountHome(key: ValueKey(user.id));
  }
}
