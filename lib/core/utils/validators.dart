/// Field level validation shared by the form and the unit tests.
class Validators {
  const Validators._();

  static final RegExp _email = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');
  static final RegExp _contact = RegExp(r'^\+?[0-9][0-9\s\-()]{6,17}$');

  static String? name(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) return 'Please enter your name.';
    if (text.length < 2) return 'That name looks too short.';
    if (text.length > 80) return 'Please keep the name under 80 characters.';
    return null;
  }

  static String? email(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) return 'Please enter your email.';
    if (!_email.hasMatch(text)) return 'Enter a valid email address.';
    return null;
  }

  static String? contact(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) return 'Please enter a contact number.';
    if (!_contact.hasMatch(text)) return 'Enter a valid contact number.';
    return null;
  }

  static String? description(String? value) {
    final String text = (value ?? '').trim();
    if (text.isEmpty) return 'Please describe the issue.';
    if (text.length < 10) return 'Add a little more detail (10 characters or more).';
    if (text.length > 2000) return 'Please keep it under 2000 characters.';
    return null;
  }
}
