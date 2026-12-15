import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/passcode.dart';
import '../../core/utils/validators.dart';
import '../../logic/auth/auth_bloc.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/field_decoration.dart';
import '../widgets/primary_button.dart';

/// Owner sign-in. Google through Firebase when a config is present, otherwise
/// the owner registered on this phone unlocks it with their passcode.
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
                              if (state.hasDeviceOwner)
                                _UnlockForm(busy: busy, error: state.error)
                              else
                                _SetupForm(
                                  busy: busy,
                                  error: state.error,
                                  showGoogle: state.firebaseConfigured,
                                ),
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
                                'Feedback stays on this phone. Only the owner can open the dashboard or export it.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.muted.withValues(alpha: 0.9),
                                  height: 1.4,
                                ),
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

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 6),
        Text(subtitle, style: const TextStyle(fontSize: 13, height: 1.45, color: AppColors.muted)),
      ],
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.error);

  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Text(
        error!,
        style: const TextStyle(fontSize: 13, color: AppColors.danger, height: 1.4),
      ),
    );
  }
}

class _UnlockForm extends StatefulWidget {
  const _UnlockForm({required this.busy, this.error});

  final bool busy;
  final String? error;

  @override
  State<_UnlockForm> createState() => _UnlockFormState();
}

class _UnlockFormState extends State<_UnlockForm> {
  final TextEditingController _passcode = TextEditingController();

  @override
  void dispose() {
    _passcode.dispose();
    super.dispose();
  }

  void _unlock() {
    if (_passcode.text.trim().isEmpty) return;
    context.read<AuthBloc>().add(AuthDeviceOwnerUnlockRequested(_passcode.text));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _CardHeader(
          title: 'Owner sign in',
          subtitle: 'Enter the passcode set on this phone to open the dashboard and export feedback.',
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _passcode,
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: Passcode.maxLength,
          onSubmitted: (_) => _unlock(),
          decoration: fieldDecoration(label: 'Passcode', hint: '••••').copyWith(counterText: ''),
        ),
        _ErrorText(widget.error),
        const SizedBox(height: 18),
        PrimaryButton(
          label: 'Unlock',
          icon: Icons.lock_open,
          loading: widget.busy,
          onPressed: widget.busy ? null : _unlock,
        ),
      ],
    );
  }
}

class _SetupForm extends StatefulWidget {
  const _SetupForm({required this.busy, required this.showGoogle, this.error});

  final bool busy;
  final bool showGoogle;
  final String? error;

  @override
  State<_SetupForm> createState() => _SetupFormState();
}

class _SetupFormState extends State<_SetupForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _passcode = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _passcode.dispose();
    super.dispose();
  }

  void _setup() {
    if (_formKey.currentState?.validate() != true) return;
    context.read<AuthBloc>().add(AuthDeviceOwnerSetupRequested(
          name: _name.text,
          email: _email.text,
          passcode: _passcode.text,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _CardHeader(
          title: 'Set up this phone',
          subtitle: widget.showGoogle
              ? 'Sign in with Google, or set up the owner of this phone instead.'
              : 'Register the device owner here. Feedback and the CSV export stay behind this passcode.',
        ),
        if (widget.showGoogle) ...<Widget>[
          const SizedBox(height: 18),
          SizedBox(
            height: 54,
            width: double.infinity,
            child: OutlinedButton(
              onPressed: widget.busy
                  ? null
                  : () => context.read<AuthBloc>().add(const AuthGoogleSignInRequested()),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _GoogleBadge(),
                  SizedBox(width: 10),
                  Text(
                    'Continue with Google',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: <Widget>[
              Expanded(child: Divider(color: AppColors.border)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text('or', style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ),
              Expanded(child: Divider(color: AppColors.border)),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: Column(
            children: <Widget>[
              TextFormField(
                controller: _name,
                validator: Validators.name,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: fieldDecoration(label: 'Your name', hint: 'Owner name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                validator: Validators.email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: fieldDecoration(label: 'Your email', hint: 'you@example.com'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passcode,
                validator: Passcode.validate,
                keyboardType: TextInputType.number,
                maxLength: Passcode.maxLength,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _setup(),
                decoration: fieldDecoration(
                  label: 'Choose a passcode',
                  hint: '4 to 8 digits',
                ).copyWith(counterText: ''),
              ),
            ],
          ),
        ),
        _ErrorText(widget.error),
        const SizedBox(height: 18),
        PrimaryButton(
          label: 'Set up and continue',
          icon: Icons.arrow_forward,
          loading: widget.busy,
          onPressed: widget.busy ? null : _setup,
        ),
        if (!widget.showGoogle) ...<Widget>[
          const SizedBox(height: 14),
          const NoticeBanner(
            message: 'Google sign-in turns on automatically once a Firebase config is added to the build. Until then the owner lives on this phone.',
          ),
        ],
      ],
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
