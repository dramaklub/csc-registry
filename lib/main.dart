import 'widgets/clinic_feedback.dart';
import 'widgets/clinic_connection.dart';
import 'widgets/clinic_motion.dart';

import 'package:flutter/material.dart';

import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'clinic_client.dart';
import 'pages/auth/auth_screen.dart';
import 'pages/account_home.dart';
import 'pages/auth/reset_password_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: clinicUrl, anonKey: clinicPublishableKey);
  runApp(const ClinicApp());
}

class ClinicApp extends StatelessWidget {
  const ClinicApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'The Registry',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'DM Sans',
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontFamily: 'Nunito'),
        displayMedium: TextStyle(fontFamily: 'Nunito'),
        displaySmall: TextStyle(fontFamily: 'Nunito'),
        headlineLarge: TextStyle(fontFamily: 'Nunito'),
        headlineMedium: TextStyle(fontFamily: 'Nunito'),
        headlineSmall: TextStyle(fontFamily: 'Nunito'),
        titleLarge: TextStyle(fontFamily: 'Nunito'),
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF53179C),
        primary: const Color(0xFF5B3F91),
        onPrimary: Colors.white,
        secondaryContainer: const Color(0xFFEEE7F5),
        onSecondaryContainer: const Color(0xFF513878),
        surface: const Color(0xFFF8F8F8),
      ),
      scaffoldBackgroundColor: const Color(0xFFF8F8F8),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFFFAF9F6),
        surfaceTintColor: Colors.transparent,
        dragHandleColor: Color(0xFFC9BDD8),
        dragHandleSize: Size(40, 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const ClinicPageTransitionsBuilder(),
        },
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          disabledBackgroundColor: const Color(0xFFE3DDE9),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF594091),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    ),
    home: const _AuthGate(),
    builder: (_, child) => ClinicConnection(child: child!),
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
