String? validateName(String? v) =>
    (v ?? '').trim().isEmpty ? 'Name is required' : null;

String? validateEmail(String? v) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$').hasMatch((v ?? '').trim())
        ? null
        : 'Enter a valid email';

String? validatePhone(String? v) {
  final text = (v ?? '').trim();
  final digits = text.replaceAll(RegExp(r'\D'), '').length;
  final allowed = RegExp(r'^\+?[\d\s\-().]+$').hasMatch(text);
  return allowed && digits >= 7 && digits <= 15
      ? null
      : 'Enter a valid phone number';
}