import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/validators.dart';
import '../../data/models/feedback_draft.dart';
import '../../data/models/picked_media.dart';
import '../../data/repositories/feedback_repository.dart';

enum FormStep { details, description, media, thankYou }

enum SubmissionStatus { idle, submitting, failure }

class FeedbackFormState extends Equatable {
  const FeedbackFormState({
    this.step = FormStep.details,
    this.draft = const FeedbackDraft(),
    this.media = const <PickedMedia>[],
    this.status = SubmissionStatus.idle,
    this.error,
    this.submittedId,
  });

  final FormStep step;
  final FeedbackDraft draft;
  final List<PickedMedia> media;
  final SubmissionStatus status;
  final String? error;
  final int? submittedId;

  bool get isSubmitting => status == SubmissionStatus.submitting;

  FeedbackFormState copyWith({
    FormStep? step,
    FeedbackDraft? draft,
    List<PickedMedia>? media,
    SubmissionStatus? status,
    String? error,
    int? submittedId,
    bool clearError = false,
  }) {
    return FeedbackFormState(
      step: step ?? this.step,
      draft: draft ?? this.draft,
      media: media ?? this.media,
      status: status ?? this.status,
      error: clearError ? null : (error ?? this.error),
      submittedId: submittedId ?? this.submittedId,
    );
  }

  @override
  List<Object?> get props => <Object?>[step, draft, media, status, error, submittedId];
}

sealed class FeedbackFormEvent {
  const FeedbackFormEvent();
}

class FormDetailsSubmitted extends FeedbackFormEvent {
  const FormDetailsSubmitted({required this.name, required this.email, required this.contact});
  final String name;
  final String email;
  final String contact;
}

class FormDescriptionSubmitted extends FeedbackFormEvent {
  const FormDescriptionSubmitted(this.description);
  final String description;
}

class FormBackRequested extends FeedbackFormEvent {
  const FormBackRequested();
}

class FormMediaAdded extends FeedbackFormEvent {
  const FormMediaAdded(this.media);
  final PickedMedia media;
}

class FormMediaRemoved extends FeedbackFormEvent {
  const FormMediaRemoved(this.index);
  final int index;
}

class FormSubmitRequested extends FeedbackFormEvent {
  const FormSubmitRequested({required this.ownerEmail});
  final String ownerEmail;
}

class FormReset extends FeedbackFormEvent {
  const FormReset();
}

class FeedbackFormBloc extends Bloc<FeedbackFormEvent, FeedbackFormState> {
  FeedbackFormBloc({required this.repository}) : super(const FeedbackFormState()) {
    on<FormDetailsSubmitted>(_onDetails);
    on<FormDescriptionSubmitted>(_onDescription);
    on<FormBackRequested>(_onBack);
    on<FormMediaAdded>(_onMediaAdded);
    on<FormMediaRemoved>(_onMediaRemoved);
    on<FormSubmitRequested>(_onSubmit);
    on<FormReset>(_onReset);
  }

  static const int maxAttachments = 5;

  final FeedbackRepository repository;

  void _onDetails(FormDetailsSubmitted event, Emitter<FeedbackFormState> emit) {
    final String? error = Validators.name(event.name) ??
        Validators.email(event.email) ??
        Validators.contact(event.contact);
    if (error != null) {
      emit(state.copyWith(error: error));
      return;
    }
    emit(state.copyWith(
      draft: state.draft.copyWith(
        name: event.name.trim(),
        email: event.email.trim(),
        contact: event.contact.trim(),
      ),
      step: FormStep.description,
      clearError: true,
    ));
  }

  void _onDescription(FormDescriptionSubmitted event, Emitter<FeedbackFormState> emit) {
    final String? error = Validators.description(event.description);
    if (error != null) {
      emit(state.copyWith(error: error));
      return;
    }
    emit(state.copyWith(
      draft: state.draft.copyWith(description: event.description.trim()),
      step: FormStep.media,
      clearError: true,
    ));
  }

  void _onBack(FormBackRequested event, Emitter<FeedbackFormState> emit) {
    switch (state.step) {
      case FormStep.details:
        break;
      case FormStep.description:
        emit(state.copyWith(step: FormStep.details, clearError: true));
      case FormStep.media:
        emit(state.copyWith(step: FormStep.description, clearError: true));
      case FormStep.thankYou:
        break;
    }
  }

  void _onMediaAdded(FormMediaAdded event, Emitter<FeedbackFormState> emit) {
    if (state.media.length >= maxAttachments) {
      emit(state.copyWith(error: 'You can attach up to $maxAttachments files.'));
      return;
    }
    emit(state.copyWith(
      media: <PickedMedia>[...state.media, event.media],
      clearError: true,
    ));
  }

  void _onMediaRemoved(FormMediaRemoved event, Emitter<FeedbackFormState> emit) {
    if (event.index < 0 || event.index >= state.media.length) return;
    final List<PickedMedia> updated = <PickedMedia>[...state.media]..removeAt(event.index);
    emit(state.copyWith(media: updated, clearError: true));
  }

  Future<void> _onSubmit(FormSubmitRequested event, Emitter<FeedbackFormState> emit) async {
    if (state.isSubmitting) return;
    if (!state.draft.isComplete) {
      emit(state.copyWith(error: 'Please complete every step before submitting.'));
      return;
    }
    emit(state.copyWith(status: SubmissionStatus.submitting, clearError: true));
    try {
      final int id = await repository.submit(
        ownerEmail: event.ownerEmail,
        draft: state.draft,
        media: state.media,
      );
      emit(state.copyWith(
        status: SubmissionStatus.idle,
        step: FormStep.thankYou,
        submittedId: id,
      ));
    } catch (error) {
      emit(state.copyWith(
        status: SubmissionStatus.failure,
        error: 'Could not save the feedback. Please try again.',
      ));
    }
  }

  void _onReset(FormReset event, Emitter<FeedbackFormState> emit) {
    emit(const FeedbackFormState());
  }
}
