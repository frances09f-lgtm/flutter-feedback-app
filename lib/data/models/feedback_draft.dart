import 'package:equatable/equatable.dart';

/// What the submitter has typed in so far, across the three form screens.
class FeedbackDraft extends Equatable {
  const FeedbackDraft({
    this.name = '',
    this.email = '',
    this.contact = '',
    this.description = '',
  });

  final String name;
  final String email;
  final String contact;
  final String description;

  FeedbackDraft copyWith({String? name, String? email, String? contact, String? description}) {
    return FeedbackDraft(
      name: name ?? this.name,
      email: email ?? this.email,
      contact: contact ?? this.contact,
      description: description ?? this.description,
    );
  }

  bool get isComplete =>
      name.trim().isNotEmpty &&
      email.trim().isNotEmpty &&
      contact.trim().isNotEmpty &&
      description.trim().isNotEmpty;

  @override
  List<Object?> get props => <Object?>[name, email, contact, description];
}
