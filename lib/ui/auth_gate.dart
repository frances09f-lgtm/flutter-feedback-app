import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/di/service_locator.dart';
import '../core/theme/app_theme.dart';
import '../data/services/auth_service.dart';
import '../logic/auth/auth_bloc.dart';
import 'screens/feedback_flow_page.dart';
import 'screens/login_screen.dart';

/// Chooses between the login screen and the feedback flow based on the
/// signed-in owner.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>(
      create: (BuildContext context) =>
          AuthBloc(locator<AuthService>())..add(const AuthStarted()),
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (BuildContext context, AuthState state) {
          final OwnerAccount? account = state.account;
          if (state.status == AuthStatus.checking) {
            return const _Splash();
          }
          if (state.status == AuthStatus.signedIn && account != null) {
            return FeedbackFlowPage(owner: account);
          }
          return const LoginScreen();
        },
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: SizedBox(
          height: 26,
          width: 26,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.primary),
        ),
      ),
    );
  }
}
