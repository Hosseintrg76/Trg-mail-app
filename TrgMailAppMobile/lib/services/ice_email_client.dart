// Native ice.email HTTPS WebMail Client for Android & iOS
// - Isolated per-account cookies (50+ accounts never collide)
// - Gentle global sequential queue (1.5s spacing) to prevent server rate-limiting
// - Strict 15s timeout & automatic Android/iOS VPN routing

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/mail_models.dart';
import 'otp_extractor.dart';

class _IceQueue {
  static Future<void> _tail = Future.value();
  static DateTime _lastReq = DateTime.fromMillisecondsSinceEpoch(0);
  static const _minGap = Duration(milliseconds: 1500);

  static Future<T> run<T>(Future<T> Function() fn) {
    final completer = Completer<T>();
    _tail = _tail.then((_) async {
      final elapsed = DateTime.now().difference(_lastReq);
      if (elapsed < _minGap) {
        await Future.delayed(_minGap - elapsed);
      }
      _lastReq = DateTime.now();
      try {
        completer.complete(await fn());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }
}

class IceEmailClient {
  final EmailAccount account;
  final String password;
  final Map<String, String> _cookies = {};
  String _csrf = '';
  String _inertiaVersion = '';
  bool _loggedIn = false;

  IceEmailClient({required this.account, required this.password});

  static const _timeout = Duration(seconds: 15);
  static const _ua =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

  void _captureCookies(Map<String, String> headers) {
    final raw = headers['set-cookie'];
    if (raw == null || raw.isEmpty) return;
    for (final part in raw.split(RegExp(r',(?=[^;]+=[^;]+)'))) {
      final first = part.split(';').first;
      final eq = first.indexOf('=');
      if (eq > 0) {
        _cookies[first.substring(0, eq).trim()] = first.substring(eq + 1).trim();
      }
    }
  }

  String get _cookieHeader => _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');

  Future<void> login() async {
    await _IceQueue.run(() async {
      _cookies.clear();
      _loggedIn = false;

      final client = http.Client();
      try {
        final r1 = await client
            .get(Uri.parse('https://ice.email/login'), headers: {'User-Agent': _ua, 'Accept': 'text/html'})
            .timeout(_timeout);
        if (r1.statusCode != 200) {
          throw Exception('ice.email returned HTTP ${r1.statusCode}');
        }
        _captureCookies(r1.headers);

        final csrfMatch = RegExp(r'name="csrf-token" content="([^"]+)"').firstMatch(r1.body);
        final verMatch = RegExp(r'&quot;version&quot;:&quot;([^&]+)&quot;').firstMatch(r1.body);
        _csrf = csrfMatch?.group(1) ?? '';
        _inertiaVersion = verMatch?.group(1) ?? '';

        if (_csrf.isEmpty) {
          throw Exception('Could not initialize ice.email session.');
        }

        await Future.delayed(const Duration(milliseconds: 300));

        final req = http.Request('POST', Uri.parse('https://ice.email/login'))
          ..followRedirects = false
          ..headers.addAll({
            'User-Agent': _ua,
            'Content-Type': 'application/json',
            'Accept': 'text/html, application/xhtml+xml, application/json',
            'X-CSRF-TOKEN': _csrf,
            'X-Inertia': 'true',
            'X-Inertia-Version': _inertiaVersion,
            'X-Requested-With': 'XMLHttpRequest',
            'Cookie': _cookieHeader,
          })
          ..body = jsonEncode({'email': account.email, 'password': password, 'remember': true});

        final streamed = await client.send(req).timeout(_timeout);
        final r2 = await http.Response.fromStream(streamed).timeout(_timeout);
        _captureCookies(r2.headers);

        if (r2.statusCode == 302 || r2.statusCode == 303) {
          final loc = r2.headers['location'] ?? '';
          if (loc.contains('/login')) {
            throw Exception('Invalid email or password for ice.email.');
          }
          _loggedIn = true;
          return;
        }

        if (r2.statusCode == 200 || r2.statusCode == 422) {
          final body = jsonDecode(r2.body) as Map<String, dynamic>;
          final errs = (body['props']?['errors'] ?? body['errors']) as Map?;
          if (errs != null && errs.isNotEmpty) {
            throw Exception(errs.values.first.toString());
          }
          if (body['component'] == 'Mail/Inbox') {
            _loggedIn = true;
            return;
          }
        }

        throw Exception('ice.email login failed (HTTP ${r2.statusCode})');
      } finally {
        client.close();
      }
    });
  }

  Future<List<MailMessage>> fetchInbox() async {
    if (!_loggedIn) {
      await login();
    }

    Future<http.Response> doGet() async {
      final client = http.Client();
      try {
        final req = http.Request('GET', Uri.parse('https://ice.email/mail/inbox'))
          ..followRedirects = false
          ..headers.addAll({
            'User-Agent': _ua,
            'Accept': 'application/json',
            'X-Inertia': 'true',
            'X-Inertia-Version': _inertiaVersion,
            'X-Requested-With': 'XMLHttpRequest',
            'Cookie': _cookieHeader,
          });
        final streamed = await client.send(req).timeout(_timeout);
        return await http.Response.fromStream(streamed).timeout(_timeout);
      } finally {
        client.close();
      }
    }

    var r = await _IceQueue.run(doGet);
    _captureCookies(r.headers);

    if (r.statusCode == 409 || r.statusCode == 302 || r.statusCode == 401 || r.statusCode == 419) {
      await login();
      r = await _IceQueue.run(doGet);
      _captureCookies(r.headers);
    }

    if (r.statusCode != 200) {
      throw Exception('ice.email inbox HTTP ${r.statusCode}');
    }

    final payload = jsonDecode(r.body) as Map<String, dynamic>;
    final rawList = (payload['props']?['emails']?['data'] as List?) ?? const [];

    return rawList.map((raw) {
      final item = raw as Map<String, dynamic>;
      final subject = (item['subject'] as String?) ?? '(No Subject)';
      final rawPreview = (item['preview'] as String?) ?? '';
      final cleanText = stripHtml(rawPreview).replaceAll(RegExp(r'[\u200B-\u200F\uFEFF]'), '').trim();
      final snippet = cleanText.replaceAll(RegExp(r'\s+'), ' ');
      final htmlBody = (item['body_html'] ?? item['html'] ?? '') as String;
      final fullText = (item['body_text'] ?? item['text'] ?? cleanText) as String;

      int dateMs = DateTime.now().millisecondsSinceEpoch;
      final fullDateStr = item['received_at_full'] as String?;
      if (fullDateStr != null && fullDateStr.isNotEmpty) {
        final parsed = DateTime.tryParse('${fullDateStr.replaceFirst(' ', 'T')}Z');
        if (parsed != null) dateMs = parsed.millisecondsSinceEpoch;
      }

      final extracted = extractOtpAndLinks(
        subject: subject,
        text: fullText,
        html: htmlBody.isNotEmpty ? htmlBody : rawPreview,
      );

      return MailMessage(
        id: '${account.id}:ice:${item['id']}',
        accountId: account.id,
        accountEmail: account.email,
        accountLabel: account.label.isNotEmpty ? account.label : account.email.split('@').first,
        accountColor: account.colorValue,
        uid: 'ice:${item['id']}',
        fromName: (item['from_name'] as String?) ?? (item['from_email'] as String?) ?? 'Unknown',
        fromEmail: (item['from_email'] as String?) ?? '',
        subject: subject,
        snippet: snippet.length > 180 ? snippet.substring(0, 180) : snippet,
        text: fullText,
        html: htmlBody,
        date: dateMs,
        read: item['is_read'] == true,
        otpCode: extracted.otpCode,
        otpCodes: extracted.otpCodes,
        verifyLinks: extracted.verifyLinks,
        isVerification: extracted.isVerification,
      );
    }).toList();
  }
}
