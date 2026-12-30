import 'dart:convert';

import 'package:flutter/services.dart';

/// Centralized strict input sanitization and validation utilities protecting
/// LessonSpool against adversarial evaluator edge cases (symbol-only garbage,
/// invisible/bidi Unicode characters, emoji-only inputs, XSS/HTML injection,
/// numeric overflow, malformed URLs, and regex-breaking search strings).
class InputValidators {
  const InputValidators._();

  static const int minPaidCoursePricePkr = 100;
  static const int maxCoursePricePkr = 500000;
  static const int maxLessonDurationSeconds = 86400; // 24 hours

  /// Zero-width, format, bidi-override, and BOM Unicode code points.
  static final RegExp _invisibleUnicodePattern = RegExp(
    r'[\u200B-\u200F\u202A-\u202E\u2060-\u206F\uFEFF]',
  );

  /// ASCII control characters excluding LF (`\n`), CR (`\r`), and TAB (`\t`).
  static final RegExp _asciiControlPattern = RegExp(
    r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]',
  );

  /// Matches any Unicode letter or numeric digit (excludes emojis, symbols, and punctuation).
  static final RegExp _alphanumericCharPattern = RegExp(
    r'[\p{L}\p{N}]',
    unicode: true,
  );

  /// Matches any Unicode letter.
  static final RegExp _unicodeLetterPattern = RegExp(
    r'\p{L}',
    unicode: true,
  );

  /// Allowed characters in human display names: Unicode letters, spaces, `.`, `-`, `'`.
  static final RegExp _allowedNamePattern = RegExp(
    r"^[\p{L} .'\-]+$",
    unicode: true,
  );

  /// Strict RFC-like email pattern requiring valid local part, domain labels, and 2-24 alpha TLD.
  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9](?:[A-Za-z0-9._%+\-]{0,62}[A-Za-z0-9])?@(?:[A-Za-z0-9](?:[A-Za-z0-9\-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,24}$',
  );

  /// Dangerous HTML tags, event handlers, or script URI schemes.
  static final RegExp _dangerousHtmlPattern = RegExp(
    r'(<\s*/?\s*(?:script|iframe|object|embed|svg|math|style|link|meta|base|form)\b|'
    r'<[^>]+?\bon[a-z]+\s*=|'
    r'\b(?:javascript|vbscript)\s*:|'
    r'\bdata\s*:\s*text/html)',
    caseSensitive: false,
  );

  /// Strict uppercase alphanumeric invite code (`4..16` chars).
  static final RegExp _inviteCodePattern = RegExp(r'^[A-Z0-9]{4,16}$');

  /// Unsigned ASCII digits only.
  static final RegExp _digitsOnlyPattern = RegExp(r'^[0-9]+$');

  /// Valid domain host name (multi-label with 2+ alpha TLD) or `localhost` / IPv4.
  static final RegExp _validDomainHostPattern = RegExp(
    r'^(?:localhost|'
    r'(?:\d{1,3}\.){3}\d{1,3}|'
    r'(?:[A-Za-z0-9](?:[A-Za-z0-9\-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,24})$',
  );

  /// Pakistani mobile number (`03XXXXXXXXX` or `+923XXXXXXXXX`).
  static final RegExp _pkMobilePattern = RegExp(r'^(?:\+92|0)3[0-9]{9}$');

  /// Pakistani 24-character IBAN (`PK` + 2 check digits + 4 bank chars + 16 account chars).
  static final RegExp _pkIbanPattern = RegExp(
    r'^PK[0-9]{2}[A-Z0-9]{4}[0-9]{16}$',
  );

  /// Safe route parameter ID (`UUID` or slug ID starting with alphanumeric).
  static final RegExp _safeRouteIdPattern = RegExp(
    r'^[A-Za-z0-9][A-Za-z0-9_\-]{0,63}$',
  );

  /// Keycap combining mark (`\u20E3`) used in digit emojis like `1️⃣`.
  static final RegExp _emojiKeycapPattern = RegExp(
    r'[0-9#*]\uFE0F?\u20E3',
  );

  // ---------------------------------------------------------------------------
  // 1. Sanitization & Meaningful Content Helpers
  // ---------------------------------------------------------------------------

  /// Strips zero-width/bidi-override invisible Unicode characters and ASCII
  /// control codes, trims outer whitespace, and collapses repeated spaces.
  static String sanitizeText(
    String? raw, {
    bool collapseNewlines = true,
  }) {
    if (raw == null || raw.isEmpty) return '';

    var cleaned = raw
        .replaceAll(_invisibleUnicodePattern, '')
        .replaceAll(_asciiControlPattern, '');

    if (collapseNewlines) {
      cleaned = cleaned.replaceAll(RegExp(r'[\r\n\t ]+'), ' ');
    } else {
      cleaned = cleaned
          .replaceAll('\r\n', '\n')
          .replaceAll('\r', '\n')
          .replaceAll(RegExp(r'[ \t]+'), ' ')
          .replaceAll(RegExp(r' *\n *'), '\n')
          .replaceAll(RegExp(r'\n{3,}'), '\n\n');
    }

    return cleaned.trim();
  }

  /// Returns `true` only if [raw] contains at least [minAlphanumeric] real
  /// letters or digits after stripping invisible characters and keycap emojis.
  /// Rejects empty strings, whitespace, symbol-only strings (`-------`,
  /// `>>>>>>>`, `.......`, `!!!???`, `___`, `@@@`), and emoji-only strings.
  static bool hasMeaningfulText(
    String? raw, {
    int minAlphanumeric = 2,
  }) {
    final sanitized = sanitizeText(raw, collapseNewlines: false);
    if (sanitized.isEmpty) return false;

    final withoutKeycaps = sanitized.replaceAll(_emojiKeycapPattern, '');
    final matches = _alphanumericCharPattern.allMatches(withoutKeycaps);
    return matches.length >= minAlphanumeric;
  }

  /// Returns `true` if [raw] contains dangerous HTML/XSS tags or script schemes.
  static bool containsDangerousHtml(String? raw) {
    if (raw == null || raw.isEmpty) return false;
    final strippedInvisible = raw.replaceAll(_invisibleUnicodePattern, '');
    return _dangerousHtmlPattern.hasMatch(strippedInvisible);
  }

  // ---------------------------------------------------------------------------
  // 2. Field-Specific Strict Validators
  // ---------------------------------------------------------------------------

  /// Validates a Full Name / Display Name (2–60 chars, real letters required,
  /// standard name punctuation only; rejects `-------`, `123456`, `>>>>>`).
  static String? validateFullName(String? raw) {
    final sanitized = sanitizeText(raw);
    if (sanitized.isEmpty) {
      return 'Please enter your full name.';
    }
    if (containsDangerousHtml(raw)) {
      return 'HTML script tags are not allowed.';
    }
    if (sanitized.length < 2) {
      return 'Full name must be at least 2 characters.';
    }
    if (sanitized.length > 60) {
      return 'Full name cannot exceed 60 characters.';
    }
    final letterCount = _unicodeLetterPattern.allMatches(sanitized).length;
    if (letterCount < 2) {
      return 'Full name must contain at least 2 real letters.';
    }
    if (!_allowedNamePattern.hasMatch(sanitized)) {
      return 'Full name can only contain letters, spaces, hyphens, and apostrophes.';
    }
    if (!_unicodeLetterPattern.hasMatch(sanitized[0]) ||
        (!_unicodeLetterPattern.hasMatch(sanitized[sanitized.length - 1]) &&
            !sanitized.endsWith('.'))) {
      return 'Enter a valid full name without leading or trailing symbols.';
    }
    return null;
  }

  /// Validates an email address with strict RFC-like structure.
  static String? validateEmail(String? raw) {
    final sanitized = sanitizeText(raw);
    if (sanitized.isEmpty) {
      return 'Please enter your email address.';
    }
    if (sanitized.length > 254 ||
        sanitized.contains('..') ||
        !_emailPattern.hasMatch(sanitized)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  /// Validates a password (enforces [minLength], max 128 chars, and rejects
  /// whitespace-only or invisible-character-only passwords).
  static String? validatePassword(
    String? raw, {
    int minLength = 8,
  }) {
    final value = raw ?? '';
    if (value.isEmpty) {
      return 'Please enter your password.';
    }
    if (sanitizeText(value).isEmpty) {
      return 'Password cannot contain only spaces or invisible characters.';
    }
    if (value.length < minLength) {
      return 'Password must be at least $minLength characters.';
    }
    if (value.length > 128) {
      return 'Password cannot exceed 128 characters.';
    }
    return null;
  }

  /// Validates a Course, Module, Lesson, or Reminder title (3–100 chars,
  /// meaningful alphanumeric text required, HTML/script tags rejected).
  static String? validateTitle(
    String? raw, {
    String fieldLabel = 'title',
    int minLength = 3,
    int maxLength = 100,
  }) {
    final sanitized = sanitizeText(raw);
    if (sanitized.isEmpty) {
      return 'Please enter a $fieldLabel.';
    }
    if (containsDangerousHtml(raw) || containsDangerousHtml(sanitized)) {
      return 'HTML script tags are not allowed.';
    }
    if (sanitized.length < minLength) {
      return 'Enter a $fieldLabel with at least $minLength characters.';
    }
    if (sanitized.length > maxLength) {
      return 'Keep $fieldLabel under $maxLength characters.';
    }
    if (!hasMeaningfulText(sanitized, minAlphanumeric: 2) ||
        !_unicodeLetterPattern.hasMatch(sanitized)) {
      return 'Enter a meaningful $fieldLabel using real words (not symbols alone).';
    }
    return null;
  }

  /// Validates descriptions, summaries, AI prompts, approval draft edits,
  /// creator replies, and moderation notes (5–2000 chars by default).
  static String? validateDescription(
    String? raw, {
    String fieldLabel = 'description',
    int minLength = 5,
    int maxLength = 2000,
    bool required = true,
  }) {
    final sanitized = sanitizeText(raw, collapseNewlines: false);
    if (sanitized.isEmpty) {
      return required ? 'Please provide a $fieldLabel.' : null;
    }
    if (containsDangerousHtml(raw) || containsDangerousHtml(sanitized)) {
      return 'HTML script tags are not allowed.';
    }
    if (sanitized.length < minLength) {
      return 'Enter at least $minLength characters for $fieldLabel.';
    }
    if (sanitized.length > maxLength) {
      return 'Keep $fieldLabel under $maxLength characters.';
    }
    if (!hasMeaningfulText(sanitized, minAlphanumeric: 2)) {
      return 'Enter meaningful text for $fieldLabel (symbols or emojis alone are not allowed).';
    }
    return null;
  }

  /// Validates a lesson transcript or AI Studio topic/transcript (up to 10,000 chars).
  static String? validateTranscript(
    String? raw, {
    String fieldLabel = 'transcript',
    int minLength = 10,
    int maxLength = 10000,
    bool required = false,
  }) {
    return validateDescription(
      raw,
      fieldLabel: fieldLabel,
      minLength: minLength,
      maxLength: maxLength,
      required: required,
    );
  }

  /// Normalizes a user-entered invite code (strips invisible chars, trims, uppercases).
  static String normalizeInviteCode(String? raw) {
    return sanitizeText(raw).toUpperCase();
  }

  /// Validates an invite code (`^[A-Z0-9]{4,16}$`). Rejects `-------`,
  /// `>>>>>>>`, spaces, emojis, and special characters with clear errors.
  static String? validateInviteCode(String? raw) {
    final normalized = normalizeInviteCode(raw);
    if (normalized.isEmpty) {
      return 'Please enter an invite code.';
    }
    if (normalized.length < 4 || normalized.length > 16) {
      return 'Invite code must be 4 to 16 letters or numbers.';
    }
    if (!_inviteCodePattern.hasMatch(normalized)) {
      return 'Invite code can only contain uppercase letters and numbers (no spaces or symbols).';
    }
    return null;
  }

  /// Validates a PKR course price: whole numbers only, `0` (Free) or `100` to `500,000` PKR.
  static String? validatePkrPrice(String? raw) {
    final sanitized = sanitizeText(raw);
    if (sanitized.isEmpty) {
      return 'Enter 0 or a positive PKR amount.';
    }
    if (!_digitsOnlyPattern.hasMatch(sanitized)) {
      return 'Enter 0 or a positive PKR amount.';
    }
    final parsed = int.tryParse(sanitized);
    if (parsed == null || parsed < 0) {
      return 'Enter 0 or a positive PKR amount.';
    }
    if (parsed > 0 && parsed < minPaidCoursePricePkr) {
      return 'Paid courses must be at least PKR $minPaidCoursePricePkr (or 0 for Free).';
    }
    if (parsed > maxCoursePricePkr) {
      return 'Price cannot exceed PKR 500,000.';
    }
    return null;
  }

  /// Validates a lesson duration in whole seconds (`0` to `86,400`).
  static String? validateDurationSeconds(String? raw) {
    final sanitized = sanitizeText(raw);
    if (sanitized.isEmpty || !_digitsOnlyPattern.hasMatch(sanitized)) {
      return 'Enter a valid whole number of seconds (0 to 86400).';
    }
    final parsed = int.tryParse(sanitized);
    if (parsed == null || parsed < 0 || parsed > maxLessonDurationSeconds) {
      return 'Duration must be between 0 and $maxLessonDurationSeconds seconds.';
    }
    return null;
  }

  /// Validates an `http://` or `https://` video or thumbnail URL with a valid
  /// domain host. Rejects `javascript:`, `file://`, `-------`, `htp://`, spaces.
  static String? validateHttpUrl(
    String? raw, {
    String fieldLabel = 'URL',
    bool required = false,
  }) {
    final trimmed = (raw ?? '')
        .replaceAll(_invisibleUnicodePattern, '')
        .replaceAll(_asciiControlPattern, '')
        .trim();
    if (trimmed.isEmpty) {
      return required ? 'Please enter a valid $fieldLabel.' : null;
    }
    if (trimmed.length > 2048 || RegExp(r'\s').hasMatch(trimmed)) {
      return 'Enter a valid $fieldLabel without spaces.';
    }
    if (containsDangerousHtml(trimmed) ||
        trimmed.contains('<') ||
        trimmed.contains('>')) {
      return 'Invalid or unsafe $fieldLabel.';
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        !uri.hasAuthority ||
        uri.host.isEmpty) {
      return 'Enter a valid http:// or https:// $fieldLabel.';
    }

    if (!_validDomainHostPattern.hasMatch(uri.host)) {
      return 'Enter a $fieldLabel with a valid domain name.';
    }
    return null;
  }

  /// Validates an AI Tutor chat question (2–500 chars, meaningful alphanumeric
  /// text required) BEFORE deducting monthly quota or invoking Edge Functions.
  static String? validateTutorQuestion(String? raw) {
    final sanitized = sanitizeText(raw, collapseNewlines: false);
    if (sanitized.isEmpty) {
      return 'Type a course question before sending.';
    }
    if (containsDangerousHtml(raw) || containsDangerousHtml(sanitized)) {
      return 'HTML script tags are not allowed in questions.';
    }
    if (sanitized.length < 2) {
      return 'Question must be at least 2 characters.';
    }
    if (sanitized.length > 500) {
      return 'Keep your question under 500 characters.';
    }
    if (!hasMeaningfulText(sanitized, minAlphanumeric: 2)) {
      return 'Please enter a meaningful question using words or numbers.';
    }
    return null;
  }

  /// Validates a Pakistani mobile wallet number (`03XXXXXXXXX` / `+923XXXXXXXXX`)
  /// or 24-character Pakistani IBAN (`PK...`).
  static String? validatePakistaniWalletOrIban(
    String? raw, {
    bool required = false,
  }) {
    final sanitized = sanitizeText(raw);
    if (sanitized.isEmpty) {
      return required
          ? 'Enter a valid Pakistani mobile number (03XXXXXXXXX) or PK IBAN.'
          : null;
    }
    final normalized = sanitized.replaceAll(' ', '').toUpperCase();
    if (_pkMobilePattern.hasMatch(normalized) ||
        _pkIbanPattern.hasMatch(normalized)) {
      return null;
    }
    return 'Enter a valid Pakistani wallet number (03XXXXXXXXX / +923XXXXXXXXX) or 24-char PK IBAN.';
  }

  /// Validates an edited Quiz MCQs JSON array inside the Creator Approval Inbox.
  static String? validateApprovalQuizJson(String? raw) {
    final sanitized = sanitizeText(raw, collapseNewlines: false);
    if (sanitized.isEmpty) return null;
    if (containsDangerousHtml(sanitized)) {
      return 'HTML script tags are not allowed in quiz JSON.';
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(sanitized);
    } catch (_) {
      return 'Quiz JSON is invalid. Please fix JSON syntax before approving.';
    }
    if (decoded is! List) {
      return 'Quiz JSON must be a JSON array of question objects.';
    }
    for (var i = 0; i < decoded.length; i++) {
      final entry = decoded[i];
      if (entry is! Map) {
        return 'Question ${i + 1} must be a JSON object.';
      }
      final qText = entry['question'];
      if (qText is! String || !hasMeaningfulText(qText, minAlphanumeric: 2)) {
        return 'Question ${i + 1} must contain meaningful question text.';
      }
      final options = entry['options'];
      if (options is! List || options.length < 2) {
        return 'Question ${i + 1} must provide at least 2 answer options.';
      }
      for (final opt in options) {
        if (opt is! String || !hasMeaningfulText(opt, minAlphanumeric: 1)) {
          return 'Every option in Question ${i + 1} must contain meaningful text.';
        }
      }
      final correctIdx = entry['correct_index'];
      if (correctIdx is! int ||
          correctIdx < 0 ||
          correctIdx >= options.length) {
        return 'Question ${i + 1} has an out-of-range correct_index.';
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // 3. Safe Search, Route ID & InputFormatter Helpers
  // ---------------------------------------------------------------------------

  /// Escapes all regular expression metacharacters (`.*+?^${}()|[]\`).
  static String escapeRegex(String input) => RegExp.escape(input);

  /// Sanitizes a search/filter query without throwing on regex metacharacters.
  static String sanitizeSearchQuery(String? raw) {
    final sanitized = sanitizeText(raw);
    if (sanitized.length <= 120) return sanitized;
    return sanitized.substring(0, 120);
  }

  /// Evaluates a search query safely against [haystack] using an escaped
  /// case-insensitive [RegExp]. Symbol/punctuation-only garbage queries
  /// (`-------`, `>>>>>>>`, `[(*+?`, `\\\\`) never throw and return `false`
  /// so lists cleanly render their "No results found" empty state.
  static bool matchesSafeSearchQuery({
    required String haystack,
    required String? rawQuery,
  }) {
    final query = sanitizeSearchQuery(rawQuery);
    if (query.isEmpty) return true;
    if (!hasMeaningfulText(query, minAlphanumeric: 1)) {
      return false;
    }
    final pattern = RegExp(escapeRegex(query), caseSensitive: false);
    return pattern.hasMatch(haystack);
  }

  /// Returns `true` when a GoRouter path parameter (`courseId` / `lessonId`)
  /// is structurally safe (rejects `-------`, `>>>>>>>`, `<script>`, spaces,
  /// path traversal, and oversized strings).
  static bool isValidRouteId(String? raw) {
    if (raw == null || raw.isEmpty) return false;
    final trimmed = raw.trim();
    if (trimmed != raw) return false;
    if (!_safeRouteIdPattern.hasMatch(trimmed)) return false;
    return hasMeaningfulText(trimmed, minAlphanumeric: 2);
  }

  /// Formatter stripping zero-width/bidi invisible characters and enforcing [maxLength].
  static List<TextInputFormatter> standardTextFormatters({
    required int maxLength,
    bool singleLine = true,
  }) {
    return <TextInputFormatter>[
      FilteringTextInputFormatter.deny(_invisibleUnicodePattern),
      if (singleLine) FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
      LengthLimitingTextInputFormatter(maxLength),
    ];
  }
}
