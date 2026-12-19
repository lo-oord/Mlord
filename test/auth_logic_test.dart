import 'package:flutter_test/flutter_test.dart';
import 'package:mlord/features/account/application/account_providers.dart';
import 'package:mlord/features/account/application/birth_date.dart';
import 'package:mlord/features/account/application/countries.dart';
import 'package:mlord/features/account/application/firebase_auth_errors.dart';
import 'package:mlord/features/account/application/password_rules.dart';
import 'package:mlord/features/account/application/username_rules.dart';
import 'package:mlord/features/account/domain/account_auth_state.dart';

void main() {
  group('username rules', () {
    test('accepts valid usernames', () {
      expect(usernameIssue('mlord'), isNull);
      expect(usernameIssue('reader_01'), isNull);
      expect(usernameIssue('a.b.c'), isNull);
      expect(usernameIssue('  MLord_User  '), isNull);
      expect(usernameIssue('abc'), isNull);
      expect(usernameIssue('a' * 20), isNull);
    });

    test('rejects invalid usernames', () {
      expect(usernameIssue(''), UsernameIssue.empty);
      expect(usernameIssue('ab'), UsernameIssue.tooShort);
      expect(usernameIssue('a' * 21), UsernameIssue.tooLong);
      expect(usernameIssue('user name'), UsernameIssue.invalidChars);
      expect(usernameIssue('user@name'), UsernameIssue.invalidChars);
      expect(usernameIssue('user-Name'), UsernameIssue.invalidChars);
      expect(usernameIssue('.user'), UsernameIssue.dots);
      expect(usernameIssue('user.'), UsernameIssue.dots);
      expect(usernameIssue('us..er'), UsernameIssue.dots);
      expect(usernameIssue('admin'), UsernameIssue.reserved);
      expect(usernameIssue('Support'), UsernameIssue.reserved);
      expect(usernameIssue('mlord'), UsernameIssue.reserved);
    });

    test('sanitizeUsername trims and lowercases', () {
      expect(sanitizeUsername('  Reader_01 '), 'reader_01');
    });

    test('usernameFromEmail builds safe base names', () {
      expect(usernameFromEmail('ahmed.ali@gmail.com'), 'ahmed.ali');
      expect(usernameFromEmail('ab@gmail.com'), 'mlordab');
      expect(usernameFromEmail('a..b@gmail.com'), 'a.b');
      expect(usernameFromEmail('a_very_long_local_part_here@mail.com'),
          'a_very_long_loca');
    });

    test('usernameCandidates are all valid and differ from the base', () {
      final List<String> candidates = usernameCandidates('reader');
      expect(candidates, isNotEmpty);
      for (final String name in candidates) {
        expect(usernameIssue(name), isNull);
        expect(name, isNot('reader'));
      }
    });
  });

  group('birth date and age', () {
    test('leap years and month lengths', () {
      expect(isLeapYear(2024), isTrue);
      expect(isLeapYear(2023), isFalse);
      expect(isLeapYear(2000), isTrue);
      expect(isLeapYear(1900), isFalse);
      expect(daysInMonth(2024, 2), 29);
      expect(daysInMonth(2023, 2), 28);
      expect(daysInMonth(2023, 4), 30);
      expect(daysInMonth(2023, 1), 31);
    });

    test('clampDay fixes invalid days', () {
      expect(clampDay(2023, 2, 31), 28);
      expect(clampDay(2024, 2, 31), 29);
      expect(clampDay(2023, 4, 31), 30);
      expect(clampDay(2023, 5, 15), 15);
      expect(clampDay(2023, 5, 0), 1);
    });

    test('normalizeBirthDate rejects future and impossible dates', () {
      final DateTime now = DateTime(2026, 6, 15);
      expect(normalizeBirthDate(DateTime(2026, 6, 16), now: now), isNull);
      expect(normalizeBirthDate(DateTime(2023, 2, 30), now: now), isNull);
      expect(normalizeBirthDate(null, now: now), isNull);
      expect(normalizeBirthDate(DateTime(1800, 1, 1), now: now), isNull);
      expect(
        normalizeBirthDate(DateTime(2010, 5, 4), now: now),
        DateTime(2010, 5, 4),
      );
    });

    test('ageOn handles birthdays', () {
      final DateTime now = DateTime(2026, 6, 15);
      expect(ageOn(DateTime(2012, 6, 15), now: now), 14);
      expect(ageOn(DateTime(2012, 6, 16), now: now), 13);
      expect(ageOn(DateTime(2013, 6, 15), now: now), 13);
      expect(ageOn(DateTime(2013, 6, 16), now: now), 12);
    });

    test('canRegisterWithBirthDate requires 13 years', () {
      final DateTime now = DateTime(2026, 6, 15);
      expect(
        canRegisterWithBirthDate(DateTime(2013, 6, 15), now: now),
        isTrue,
      );
      expect(
        canRegisterWithBirthDate(DateTime(2013, 6, 16), now: now),
        isFalse,
      );
      expect(
        canRegisterWithBirthDate(DateTime(2026, 7, 1), now: now),
        isFalse,
      );
      expect(canRegisterWithBirthDate(null, now: now), isFalse);
    });

    test('birthDateYears covers the last 100 years', () {
      final List<int> years = birthDateYears(now: DateTime(2026, 1, 1));
      expect(years.first, 2026);
      expect(years.last, 1926);
      expect(years.length, 101);
    });

    test('birthDateIso pads values', () {
      expect(birthDateIso(DateTime(2005, 3, 7)), '2005-03-07');
    });
  });

  group('password rules', () {
    test('requirements check length, letter and number', () {
      final PasswordRequirements weak = passwordRequirements('abc');
      expect(weak.length, isFalse);
      expect(weak.letter, isTrue);
      expect(weak.number, isFalse);
      expect(weak.allMet, isFalse);

      final PasswordRequirements ok = passwordRequirements('abcd1234');
      expect(ok.allMet, isTrue);
    });

    test('isValidPassword matches allMet', () {
      expect(isValidPassword('abcd1234'), isTrue);
      expect(isValidPassword('abcdefgh'), isFalse);
      expect(isValidPassword('12345678'), isFalse);
      expect(isValidPassword('abc123'), isFalse);
    });

    test('passwordStrength levels', () {
      expect(passwordStrength('abc'), PasswordStrength.weak);
      expect(passwordStrength('abcd1234'), PasswordStrength.medium);
      expect(passwordStrength('abcd1234!xyz'), PasswordStrength.strong);
    });
  });

  group('firebase error mapping', () {
    test('maps known codes', () {
      expect(authFailureCodeForFirebase('invalid-credential'),
          'invalid_credentials');
      expect(authFailureCodeForFirebase('wrong-password'), 'invalid_credentials');
      expect(authFailureCodeForFirebase('email-already-in-use'), 'email_taken');
      expect(authFailureCodeForFirebase('weak-password'), 'weak_password');
      expect(authFailureCodeForFirebase('too-many-requests'), 'rate_limited');
      expect(authFailureCodeForFirebase('user-disabled'), 'user_banned');
      expect(authFailureCodeForFirebase('requires-recent-login'),
          'reauth_required');
      expect(authFailureCodeForFirebase('network-request-failed'), 'network');
      expect(authFailureCodeForFirebase('credential-already-in-use'),
          'google_in_use');
      expect(authFailureCodeForFirebase('no-such-provider'), 'last_identity');
      expect(authFailureCodeForFirebase('popup-closed-by-user'), 'cancelled');
      expect(authFailureCodeForFirebase('operation-not-allowed'), 'google_config');
      expect(authFailureCodeForFirebase('anything-else'), isNull);
    });
  });

  group('guest mode providers', () {
    test('only a complete authenticated account can use the library', () {
      expect(libraryAllowedForStatus(AccountStatus.guest), isFalse);
      expect(libraryAllowedForStatus(AccountStatus.unverified), isFalse);
      expect(libraryAllowedForStatus(AccountStatus.needsProfile), isFalse);
      expect(libraryAllowedForStatus(AccountStatus.authenticated), isTrue);
    });

    test('guest state has no user or profile', () {
      const AccountAuthState guest = AccountAuthState.guest();
      expect(guest.isSignedIn, isFalse);
      expect(guest.isAuthenticated, isFalse);
      expect(guest.email, isNull);
    });
  });

  group('countries', () {
    test('lookup by code is case insensitive', () {
      expect(countryByCode('sa')?.nameEn, 'Saudi Arabia');
      expect(countryByCode('EG')?.nameAr, 'مصر');
      expect(countryByCode(null), isNull);
      expect(countryByCode('ZZ'), isNull);
    });

    test('search finds by English and Arabic names', () {
      expect(
        searchCountries('saudi', languageCode: 'en').map((c) => c.code),
        contains('SA'),
      );
      expect(
        searchCountries('مصر', languageCode: 'ar').map((c) => c.code),
        contains('EG'),
      );
      expect(
        searchCountries('zzz', languageCode: 'en'),
        isEmpty,
      );
    });
  });
}
