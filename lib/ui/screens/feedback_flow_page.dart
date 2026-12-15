import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/service_locator.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../data/models/feedback_draft.dart';
import '../../data/models/picked_media.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/media_picker_service.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/feedback_form/feedback_form_bloc.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/field_decoration.dart';
import '../widgets/primary_button.dart';
import '../widgets/step_progress.dart';
import 'owner_dashboard_page.dart';

class FeedbackFlowPage extends StatelessWidget {
  const FeedbackFlowPage({super.key, required this.owner});

  final OwnerAccount owner;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<FeedbackFormBloc>(
      create: (BuildContext context) =>
          FeedbackFormBloc(repository: locator<FeedbackRepository>()),
      child: _FeedbackFlowView(owner: owner),
    );
  }
}

class _FeedbackFlowView extends StatelessWidget {
  const _FeedbackFlowView({required this.owner});

  final OwnerAccount owner;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FeedbackFormBloc, FeedbackFormState>(
      listenWhen: (FeedbackFormState previous, FeedbackFormState current) =>
          previous.step != current.step || previous.error != current.error,
      listener: (BuildContext context, FeedbackFormState state) {
        if (state.step == FormStep.thankYou) {
          Future<void>.delayed(const Duration(milliseconds: 2400), () {
            if (context.mounted) {
              context.read<FeedbackFormBloc>().add(const FormReset());
            }
          });
        }
        final String? error = state.error;
        if (error != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(error),
                behavior: SnackBarBehavior.floating,
                backgroundColor: AppColors.ink,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
        }
      },
      builder: (BuildContext context, FeedbackFormState state) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 20,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  owner.label,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                Text(
                  owner.isDeviceOwner ? 'Device owner' : 'Signed in with Google',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.muted),
                ),
              ],
            ),
            actions: <Widget>[
              IconButton(
                tooltip: 'Feedback dashboard',
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(builder: (_) => const OwnerDashboardPage()),
                ),
                icon: const Icon(Icons.shield_outlined, color: AppColors.ink),
              ),
              IconButton(
                tooltip: 'Sign out',
                onPressed: () => context.read<AuthBloc>().add(const AuthSignOutRequested()),
                icon: const Icon(Icons.logout, color: AppColors.muted, size: 20),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: <Widget>[
                if (state.step != FormStep.thankYou)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: StepProgress(index: _stepIndex(state.step)),
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (Widget child, Animation<double> animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.04, 0),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: _stepFor(state),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  int _stepIndex(FormStep step) {
    switch (step) {
      case FormStep.details:
        return 0;
      case FormStep.description:
        return 1;
      case FormStep.media:
        return 2;
      case FormStep.thankYou:
        return 2;
    }
  }

  Widget _stepFor(FeedbackFormState state) {
    switch (state.step) {
      case FormStep.details:
        return const _DetailsStep(key: ValueKey<String>('details'));
      case FormStep.description:
        return const _DescriptionStep(key: ValueKey<String>('description'));
      case FormStep.media:
        return const _MediaStep(key: ValueKey<String>('media'));
      case FormStep.thankYou:
        return const _ThankYouStep(key: ValueKey<String>('thanks'));
    }
  }
}

class _DetailsStep extends StatefulWidget {
  const _DetailsStep({super.key});

  @override
  State<_DetailsStep> createState() => _DetailsStepState();
}

class _DetailsStepState extends State<_DetailsStep> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _contact;

  @override
  void initState() {
    super.initState();
    final FeedbackDraft draft = context.read<FeedbackFormBloc>().state.draft;
    _name = TextEditingController(text: draft.name);
    _email = TextEditingController(text: draft.email);
    _contact = TextEditingController(text: draft.contact);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _contact.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    context.read<FeedbackFormBloc>().add(FormDetailsSubmitted(
          name: _name.text,
          email: _email.text,
          contact: _contact.text,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          FadeSlideIn(
            child: Text('Who is reporting?', style: Theme.of(context).textTheme.headlineSmall),
          ),
          const SizedBox(height: 8),
          const Text(
            'So the team can follow up on this issue if they need to.',
            style: TextStyle(fontSize: 14, height: 1.45, color: AppColors.muted),
          ),
          const SizedBox(height: 26),
          Form(
            key: _formKey,
            child: Column(
              children: <Widget>[
                TextFormField(
                  controller: _name,
                  validator: Validators.name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: fieldDecoration(label: 'Full name', hint: 'Your name'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _email,
                  validator: Validators.email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: fieldDecoration(label: 'Email', hint: 'you@example.com'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _contact,
                  validator: Validators.contact,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: fieldDecoration(label: 'Contact number', hint: '+91 90000 00000'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          PrimaryButton(label: 'Continue', icon: Icons.arrow_forward, onPressed: _submit),
        ],
      ),
    );
  }
}

class _DescriptionStep extends StatefulWidget {
  const _DescriptionStep({super.key});

  @override
  State<_DescriptionStep> createState() => _DescriptionStepState();
}

class _DescriptionStepState extends State<_DescriptionStep> {
  late final TextEditingController _description;

  @override
  void initState() {
    super.initState();
    _description = TextEditingController(text: context.read<FeedbackFormBloc>().state.draft.description)
      ..addListener(_onChanged);
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _description.removeListener(_onChanged);
    _description.dispose();
    super.dispose();
  }

  void _submit() {
    context.read<FeedbackFormBloc>().add(FormDescriptionSubmitted(_description.text));
  }

  @override
  Widget build(BuildContext context) {
    final int length = _description.text.length;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          FadeSlideIn(
            child: Text('What went wrong?', style: Theme.of(context).textTheme.headlineSmall),
          ),
          const SizedBox(height: 8),
          const Text(
            'What you did, what you expected, and what happened instead. Steps to reproduce help a lot.',
            style: TextStyle(fontSize: 14, height: 1.45, color: AppColors.muted),
          ),
          const SizedBox(height: 26),
          TextField(
            controller: _description,
            maxLines: 8,
            minLines: 6,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            decoration: fieldDecoration(
              label: 'Bug or issue description',
              hint: 'Example: tapping Export closes the app after the fingerprint prompt.',
              counter: '$length / 2000',
            ),
          ),
          const SizedBox(height: 22),
          PrimaryButton(label: 'Continue', icon: Icons.arrow_forward, onPressed: _submit),
          const SizedBox(height: 8),
          Center(
            child: GhostButton(
              label: 'Back',
              icon: Icons.arrow_back,
              onPressed: () => context.read<FeedbackFormBloc>().add(const FormBackRequested()),
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaStep extends StatelessWidget {
  const _MediaStep({super.key});

  Future<void> _pick(BuildContext context, {required bool video}) async {
    final MediaPickerService picker = locator<MediaPickerService>();
    try {
      final PickedMedia? media = video ? await picker.pickVideo() : await picker.pickImage();
      if (media == null || !context.mounted) return;
      context.read<FeedbackFormBloc>().add(FormMediaAdded(media));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the gallery.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.ink,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FeedbackFormBloc, FeedbackFormState>(
      builder: (BuildContext context, FeedbackFormState state) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              FadeSlideIn(
                child: Text('Add proof (optional)', style: Theme.of(context).textTheme.headlineSmall),
              ),
              const SizedBox(height: 8),
              const Text(
                'Screenshots or a screen recording of the problem. Files are copied into your Downloads folder when you submit.',
                style: TextStyle(fontSize: 14, height: 1.45, color: AppColors.muted),
              ),
              const SizedBox(height: 22),
              if (state.media.isNotEmpty)
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: <Widget>[
                    for (int i = 0; i < state.media.length; i++)
                      _MediaTile(
                        media: state.media[i],
                        onRemove: () => context.read<FeedbackFormBloc>().add(FormMediaRemoved(i)),
                      ),
                  ],
                ),
              if (state.media.isNotEmpty) const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _PickerButton(
                      icon: Icons.add_photo_alternate_outlined,
                      label: 'Add photo',
                      onTap: () => _pick(context, video: false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PickerButton(
                      icon: Icons.videocam_outlined,
                      label: 'Add video',
                      onTap: () => _pick(context, video: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              const NoticeBanner(
                message: 'Up to 5 files. Media links are saved with your report and included in the owner CSV export.',
              ),
              const SizedBox(height: 26),
              PrimaryButton(
                label: 'Submit feedback',
                icon: Icons.check,
                loading: state.isSubmitting,
                onPressed: state.isSubmitting
                    ? null
                    : () => context.read<FeedbackFormBloc>().add(
                          FormSubmitRequested(ownerEmail: _ownerEmail(context)),
                        ),
              ),
              const SizedBox(height: 8),
              Center(
                child: GhostButton(
                  label: 'Back',
                  icon: Icons.arrow_back,
                  onPressed: () => context.read<FeedbackFormBloc>().add(const FormBackRequested()),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _ownerEmail(BuildContext context) {
    final AuthState auth = context.read<AuthBloc>().state;
    return auth.account?.email ?? 'unknown';
  }
}

class _MediaTile extends StatelessWidget {
  const _MediaTile({required this.media, required this.onRemove});

  final PickedMedia media;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 92,
            width: 92,
            child: media.isVideo
                ? Container(
                    color: AppColors.softPrimary,
                    alignment: Alignment.center,
                    child: const Icon(Icons.play_circle_outline, color: AppColors.primary, size: 30),
                  )
                : Image.file(
                    File(media.path),
                    fit: BoxFit.cover,
                    errorBuilder: (BuildContext _, Object _, StackTrace? _) => Container(
                      color: AppColors.softPrimary,
                      alignment: Alignment.center,
                      child: const Icon(Icons.image_not_supported_outlined, color: AppColors.primary),
                    ),
                  ),
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
              child: const Icon(Icons.close, size: 13, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 92,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: AppColors.primary, size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThankYouStep extends StatelessWidget {
  const _ThankYouStep({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 520),
              curve: Curves.elasticOut,
              builder: (BuildContext context, double scale, Widget? child) =>
                  Transform.scale(scale: scale, child: child),
              child: Container(
                height: 96,
                width: 96,
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  shape: BoxShape.circle,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: const Icon(Icons.check_rounded, color: Colors.white, size: 46),
              ),
            ),
            const SizedBox(height: 26),
            FadeSlideIn(
              delay: const Duration(milliseconds: 120),
              child: Text(
                'Thanks, that is in.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Your report and its media are saved on this device. Taking you back to a fresh form.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.5, color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
