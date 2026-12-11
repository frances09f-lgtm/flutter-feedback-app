import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../logic/auth/auth_bloc.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/primary_button.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (BuildContext context, AuthState state) {
        final bool busy = state.status == AuthStatus.signingIn;
        return Scaffold(
          body: Stack(
            children: <Widget>[
              Container(
                height: MediaQuery.of(context).size.height * 0.46,
                decoration: const BoxDecoration(gradient: AppColors.brandGradient),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      FadeSlideIn(
                        child: Row(
                          children: <Widget>[
                            Container(
                              height: 46,
                              width: 46,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                              ),
                              child: const Icon(Icons.forum_outlined, color: Colors.white, size: 22),
                            ),
                            const SizedBox(width: 12),
                            const Text(
                              'Feedback',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 46),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 90),
                        child: const Text(
                          'Tell us what broke,\nin two minutes.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 160),
                        child: Text(
                          'Describe the issue, attach screenshots or a screen recording, and send it straight to the team.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 60),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 220),
                        child: Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: <BoxShadow>[
                              BoxShadow(
                                color: const Color(0xFF1E1B4B).withValues(alpha: 0.10),
                                blurRadius: 30,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'Device owner sign in',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Feedback and the CSV export stay on this device and are only reachable by the account that signs in here.',
                                style: TextStyle(fontSize: 13, height: 1.45, color: AppColors.muted),
                              ),
                              const SizedBox(height: 20),
                              SizedBox(
                                height: 56,
                                width: double.infinity,
                                child: OutlinedButton(
                                  onPressed: busy ? null : () => context.read<AuthBloc>().add(const AuthGoogleSignInRequested()),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    side: const BorderSide(color: AppColors.border),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  ),
                                  child: busy
                                      ? const SizedBox(
                                          height: 22,
                                          width: 22,
                                          child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.primary),
                                        )
                                      : const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: <Widget>[
                                            _GoogleBadge(),
                                            SizedBox(width: 10),
                                            Text(
                                              'Continue with Google',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.ink,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              if (state.error != null) ...<Widget>[
                                const SizedBox(height: 14),
                                Text(
                                  state.error!,
                                  style: const TextStyle(fontSize: 13, color: AppColors.danger, height: 1.4),
                                ),
                              ],
                              if (!state.firebaseConfigured) ...<Widget>[
                                const SizedBox(height: 18),
                                const Divider(height: 1, color: AppColors.border),
                                const SizedBox(height: 14),
                                const Text(
                                  'Google sign-in is not configured in this build yet. The rest of the flow runs in a local preview session so it can be reviewed on device.',
                                  style: TextStyle(fontSize: 12.5, height: 1.45, color: AppColors.muted),
                                ),
                                const SizedBox(height: 6),
                                GhostButton(
                                  label: 'Continue in preview mode',
                                  icon: Icons.arrow_forward,
                                  onPressed: () => context.read<AuthBloc>().add(const AuthPreviewRequested()),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 280),
                        child: Row(
                          children: <Widget>[
                            const Icon(Icons.lock_outline, size: 15, color: AppColors.muted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'No feedback leaves the device. Only the signed-in owner can export it.',
                                style: TextStyle(fontSize: 12, color: AppColors.muted.withValues(alpha: 0.9), height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GoogleBadge extends StatelessWidget {
  const _GoogleBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      width: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: const Text(
        'G',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF4285F4)),
      ),
    );
  }
}
