// Smart Bilingual (English + Persian) OTP & Verification Link Extractor

class ExtractedOtpResult {
  final String? otpCode;
  final List<String> otpCodes;
  final List<String> verifyLinks;
  final bool isVerification;

  const ExtractedOtpResult({
    this.otpCode,
    this.otpCodes = const [],
    this.verifyLinks = const [],
    this.isVerification = false,
  });
}

const List<String> _otpKeywords = [
  'verification', 'verify', 'confirm', 'confirmation', 'code', 'otp', 'passcode',
  'pin', 'security', 'login', 'sign in', 'sign-in', 'signin', 'log in', '2fa',
  'two-factor', 'authenticate', 'authentication', 'one-time', 'onetime', 'token',
  'activation', 'activate', 'reset', 'password', 'access', 'enter', 'use this',
  'کد', 'تایید', 'تأیید', 'ورود', 'امنیتی', 'احراز', 'فعالسازی', 'فعال‌سازی',
  'رمز', 'یکبارمصرف', 'یکبار مصرف', 'یک‌بارمصرف', 'بازیابی', 'ثبت نام', 'ثبت‌نام',
];

const Set<String> _ignoreNumbers = {
  '2020', '2021', '2022', '2023', '2024', '2025', '2026', '2027', '2028', '2029', '2030',
  '1399', '1400', '1401', '1402', '1403', '1404', '1405', '1406',
  '0000', '1111', '9999', '1234', '8080', '3000', '443', '993',
};

String normalizeDigits(String input) {
  final buf = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x06F0 && rune <= 0x06F9) {
      buf.write(rune - 0x06F0);
    } else if (rune >= 0x0660 && rune <= 0x0669) {
      buf.write(rune - 0x0660);
    } else {
      buf.writeCharCode(rune);
    }
  }
  return buf.toString();
}

String stripHtml(String html) {
  if (html.isEmpty) return '';
  return html
      .replaceAll(RegExp(r'<style[\s\S]*?</style>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<script[\s\S]*?</script>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<head[\s\S]*?</head>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</(p|div|tr|li|h[1-6]|td)>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\n\s*\n'), '\n')
      .trim();
}

ExtractedOtpResult extractOtpAndLinks({
  required String subject,
  required String text,
  required String html,
}) {
  final cleanText = normalizeDigits(text.isNotEmpty ? text : stripHtml(html));
  final cleanSubject = normalizeDigits(subject);
  final combined = '$cleanSubject\n$cleanText';
  final lower = combined.toLowerCase();

  final hasContext = _otpKeywords.any((kw) => lower.contains(kw));

  final candidates = <({String code, String raw, int score})>[];

  void addCandidate(String code, int score) {
    final raw = code.replaceAll(RegExp(r'[\s-]'), '');
    if (raw.length < 4 || raw.length > 10) return;
    if (_ignoreNumbers.contains(raw)) return;
    if (RegExp(r'^(19|20)\d{2}$').hasMatch(raw)) return;
    if (RegExp(r'^[0-9a-f]{6}$', caseSensitive: false).hasMatch(raw) &&
        !RegExp(r'^\d{6}$').hasMatch(raw)) {
      return;
    }
    candidates.add((code: code.trim(), raw: raw, score: score));
  }

  // 1. Prefixed codes like G-123456 or 123-456
  if (hasContext) {
    for (final m in RegExp(r'\b([A-Z]-\d{5,8}|\d{3}[-\s]\d{3})\b').allMatches(combined)) {
      addCandidate(m.group(1)!, 95);
    }
  }

  // 2. Keyword + code patterns (English & Persian)
  final patterns = [
    RegExp(
      r'(?:verification|verify|security|confirmation|login|sign[\s-]?in|access|activation|one[\s-]?time|otp|pin|passcode|reset|auth(?:entication)?)\s*(?:code|pin|number|token)?\s*(?:is|:|-|=|：)?\s*[\n\r\s]*([A-Z0-9]{4,8})\b',
      caseSensitive: false,
    ),
    RegExp(r'(?:code|otp|pin|token)\s*(?:is|:|-|=|：)\s*[\n\r\s]*(\d{4,8})\b', caseSensitive: false),
    RegExp(
      r'(?:کد\s*(?:تایید|تأیید|ورود|امنیتی|فعالسازی|فعال‌سازی|یکبار\s*مصرف|احراز|بازیابی)?|رمز\s*(?:یکبار\s*مصرف|ورود|تایید)?)\s*(?:شما)?\s*(?:عبارت است از|برابر است با|:|-|=)?\s*[\n\r\s]*(\d{4,8})\b',
    ),
    RegExp(
      r'\b(\d{4,8})\s*(?:is your|is the)\s*(?:verification|security|confirmation|login|otp|one[\s-]?time|passcode|pin|code)',
      caseSensitive: false,
    ),
  ];

  for (final p in patterns) {
    for (final m in p.allMatches(combined)) {
      final val = m.group(1)!;
      if (RegExp(r'\d').allMatches(val).length >= 2) {
        addCandidate(val, 100);
      }
    }
  }

  // 3. Standalone digits in subject
  for (final m in RegExp(r'\b(\d{4,8})\b').allMatches(cleanSubject)) {
    addCandidate(m.group(1)!, hasContext ? 98 : 75);
  }

  // 4. Standalone digits on their own line
  if (hasContext) {
    for (final line in cleanText.split(RegExp(r'\r?\n'))) {
      final t = line.trim();
      if (RegExp(r'^\d{4,8}$').hasMatch(t) || RegExp(r'^\d{3}[\s-]\d{3}$').hasMatch(t)) {
        addCandidate(t, 92);
      }
    }
  }

  // 5. Fallback 6-digit number in OTP-context email
  if (hasContext && candidates.isEmpty) {
    for (final m in RegExp(r'\b(\d{6})\b').allMatches(cleanText)) {
      addCandidate(m.group(1)!, 70);
    }
  }

  candidates.sort((a, b) => b.score.compareTo(a.score));
  final seen = <String>{};
  final codes = <String>[];
  for (final c in candidates) {
    if (seen.add(c.raw)) {
      codes.add(c.code);
    }
    if (codes.length >= 3) break;
  }

  // Verification links
  final links = <String>[];
  final linkSource = html.isNotEmpty ? html : text;
  const verifyUrlKw = ['verify', 'confirm', 'activate', 'validation', 'token', 'auth', 'magic', 'login', 'reset', 'invite'];
  final seenLinks = <String>{};
  for (final m in RegExp(r'''https?://[^\s"'<>()]+''', caseSensitive: false).allMatches(linkSource)) {
    final url = m.group(0)!.replaceAll(RegExp(r'[.,;]+$'), '');
    final lowerUrl = url.toLowerCase();
    if (verifyUrlKw.any((kw) => lowerUrl.contains(kw)) &&
        !lowerUrl.contains('unsubscribe') &&
        !RegExp(r'\.(png|jpg|jpeg|gif|svg|css|js|ico|woff)(\?|$)').hasMatch(lowerUrl) &&
        seenLinks.add(url)) {
      links.add(url);
      if (links.length >= 3) break;
    }
  }

  return ExtractedOtpResult(
    otpCode: codes.isNotEmpty ? codes.first : null,
    otpCodes: codes,
    verifyLinks: links,
    isVerification: codes.isNotEmpty || (hasContext && links.isNotEmpty),
  );
}
