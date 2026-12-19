/// Pure password rules shared by the sign-up screen and the tests.
enum PasswordStrength { weak, medium, strong }

class PasswordRequirements {
  const PasswordRequirements({
    required this.length,
    required this.letter,
    required this.number,
  });

  final bool length;
  final bool letter;
  final bool number;

  bool get allMet => length && letter && number;
}

PasswordRequirements passwordRequirements(String password) {
  return PasswordRequirements(
    length: password.length >= 8,
    letter: RegExp(r'[A-Za-z]').hasMatch(password),
    number: RegExp(r'[0-9]').hasMatch(password),
  );
}

bool isValidPassword(String password) => passwordRequirements(password).allMet;

PasswordStrength passwordStrength(String password) {
  int score = 0;
  if (password.length >= 8) score += 1;
  if (password.length >= 12) score += 1;
  if (RegExp(r'[A-Za-z]').hasMatch(password) &&
      RegExp(r'[0-9]').hasMatch(password)) {
    score += 1;
  }
  if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score += 1;
  if (password.length < 8) return PasswordStrength.weak;
  if (score >= 4) return PasswordStrength.strong;
  if (score >= 2) return PasswordStrength.medium;
  return PasswordStrength.weak;
}
