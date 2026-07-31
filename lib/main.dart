import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'constants/constants.dart';
import 'screens/caregiver/caregiver_home_screen.dart';
import 'screens/clinic/clinic_home_screen.dart';
import 'screens/doctor/doctor_home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/patient/patient_home_screen.dart';
import 'screens/signin_screen.dart';
import 'screens/signup_screen.dart';
import 'screens/signup_success_screen.dart';
import 'models/models.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    const ProviderScope(
      child: CuroMeApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(child: CuroMeApp());
  }
}

class CuroMeApp extends StatelessWidget {
  const CuroMeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CuroME',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        materialTapTargetSize: MaterialTapTargetSize.padded,
        scaffoldBackgroundColor: AppColors.greyBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.indigo,
          primary: AppColors.indigo,
          secondary: AppColors.purple,
          tertiary: AppColors.emerald,
          error: AppColors.danger,
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          backgroundColor: Colors.white,
          foregroundColor: AppColors.patientText,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            borderSide: const BorderSide(color: AppColors.patientBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            borderSide: const BorderSide(color: AppColors.patientBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            borderSide: const BorderSide(color: AppColors.indigo, width: 1.5),
          ),
        ),
      ),
      initialRoute: '/login',
      routes: {
        '/login': (_) => const LoginScreen(),
        '/signin': (_) => const SignInScreen(),
        '/signup': (_) => const SignUpScreen(),
        '/signup_success': (_) => const SignupSuccessScreen(),
        '/doctor': (_) => const RoleProtectedScreen(
              expectedRole: Role.doctor,
              child: DoctorHomeScreen(),
            ),
        '/caregiver': (_) => const RoleProtectedScreen(
              expectedRole: Role.caregiver,
              child: CaregiverHomeScreen(),
            ),
        '/patient': (_) => const RoleProtectedScreen(
              expectedRole: Role.patient,
              child: PatientHomeScreen(),
            ),
        '/clinic': (_) => const RoleProtectedScreen(
              expectedRole: Role.clinicAdmin,
              child: ClinicHomeScreen(),
            ),
      },
      onUnknownRoute: (_) => MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }
}

class RoleProtectedScreen extends ConsumerStatefulWidget {
  const RoleProtectedScreen({
    required this.expectedRole,
    required this.child,
    super.key,
  });

  final Role expectedRole;
  final Widget child;

  @override
  ConsumerState<RoleProtectedScreen> createState() =>
      _RoleProtectedScreenState();
}

class _RoleProtectedScreenState extends ConsumerState<RoleProtectedScreen> {
  bool _redirectQueued = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    if (state.isAuthorizedFor(widget.expectedRole)) return widget.child;

    if (!_redirectQueued) {
      _redirectQueued = true;
      final accountRole = state.currentAccount?.role;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (accountRole != null && accountRole != widget.expectedRole) {
          state.logout();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_roleMismatchMessage(accountRole))),
          );
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/signin',
            (route) => false,
            arguments: accountRole,
          );
          return;
        }
        Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
      });
    }

    return const SizedBox.shrink();
  }
}

String _roleMismatchMessage(Role role) {
  switch (role) {
    case Role.doctor:
      return 'This account is registered as a Doctor. Please sign in through the Doctor Login page.';
    case Role.caregiver:
      return 'This account is registered as a Caregiver. Please sign in through the Caregiver Login page.';
    case Role.patient:
      return 'This account is registered as a Patient. Please sign in through the Patient Login page.';
    case Role.clinicAdmin:
      return 'This account is registered as an Administrator. Please sign in through the Admin Login page.';
  }
}
