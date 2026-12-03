final _gmail = RegExp(r'^[a-z0-9._%+-]+@(gmail|googlemail)\.com$', caseSensitive: false);
final _pin = RegExp(r'^\d{4,8}$');

bool isGmailAddress(String email) => _gmail.hasMatch(email.trim());

bool isValidPin(String pin) => _pin.hasMatch(pin.trim());

bool gmailRequiredError(Object error) {
  final text = error.toString();
  return text.contains('GMAIL_REQUIRED') || text.contains('Enter Gmail to continue');
}
