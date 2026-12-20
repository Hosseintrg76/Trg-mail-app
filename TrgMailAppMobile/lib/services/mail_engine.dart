// Multi-Account Real-Time Mail Engine (50+ IMAP & ice.email accounts + Local Push Notifications)

import 'dart:async';
import 'package:enough_mail/enough_mail.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:uuid/uuid.dart';
import '../models/mail_models.dart';
import 'ice_email_client.dart';
import 'otp_extractor.dart';
import 'providers.dart';
import 'storage_service.dart';

const List<int> kAccountColors = [
  0xFF7C3AED, 0xFF6366F1, 0xFF06B6D4, 0xFF10B981, 0xFFF59E0B,
  0xFFF43F5E, 0xFFEC4899, 0xFF3B82F6, 0xFF14B8A6, 0xFF8B5CF6,
];

class MailEngine extends ChangeNotifier {
  final StorageService _storage = StorageService();
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  final Uuid _uuid = const Uuid();

  List<EmailAccount> accounts = [];
  List<MailMessage> messages = [];
  AppSettings settings = const AppSettings();
  final Map<String, AccountStatusInfo> statuses = {};

  final Map<String, ImapClient> _imapClients = {};
  final Map<String, IceEmailClient> _iceClients = {};
  final Set<String> _syncingIds = {};
  Timer? _pollTimer;
  bool isSyncingAll = false;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await _storage.init();
    await _initNotifications();

    accounts = await _storage.loadAccounts();
    messages = await _storage.loadMessages();
    settings = await _storage.loadSettings();
    for (final a in accounts) {
      statuses[a.id] = const AccountStatusInfo();
    }
    notifyListeners();

    if (settings.autoConnectOnStart && accounts.isNotEmpty) {
      unawaited(connectAll());
    }
    _startPoller();
  }

  Future<void> _initNotifications() async {
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _notifications.initialize(const InitializationSettings(android: androidInit, iOS: iosInit));
    } catch (_) {}
  }

  Future<void> _showNotification(MailMessage msg) async {
    if (!settings.notificationsEnabled) return;
    if (settings.otpOnlyNotifications && msg.otpCode == null) return;
    try {
      final title = msg.otpCode != null
          ? '🔑 ${msg.otpCode} — ${msg.accountLabel}'
          : '📩 ${msg.accountLabel} — ${msg.fromName}';
      final body = '${msg.subject}\n${msg.snippet}';
      const androidDetails = AndroidNotificationDetails(
        'trg_mail_live',
        'Trg Mail Live Alerts',
        channelDescription: 'Real-time email and OTP code alerts',
        importance: Importance.high,
        priority: Priority.high,
      );
      const iosDetails = DarwinNotificationDetails(presentAlert: true, presentSound: true);
      await _notifications.show(
        msg.id.hashCode & 0x7FFFFFFF,
        title,
        body,
        const NotificationDetails(android: androidDetails, iOS: iosDetails),
      );
    } catch (_) {}
  }

  void _setStatus(String accountId, AccountConnectionStatus status, [String? error]) {
    final prev = statuses[accountId];
    statuses[accountId] = AccountStatusInfo(
      status: status,
      error: error,
      lastSync: status == AccountConnectionStatus.connected
          ? DateTime.now().millisecondsSinceEpoch
          : prev?.lastSync,
    );
    notifyListeners();
  }

  void _startPoller() {
    _pollTimer?.cancel();
    final sec = settings.pollIntervalSec.clamp(15, 300);
    _pollTimer = Timer.periodic(Duration(seconds: sec), (_) {
      unawaited(_pollConnectedAccounts());
    });
  }

  Future<void> _pollConnectedAccounts() async {
    for (final acc in accounts.where((a) => a.enabled)) {
      if (_syncingIds.contains(acc.id)) continue;
      final st = statuses[acc.id]?.status;
      if (st == AccountConnectionStatus.connected) {
        await syncAccount(acc.id, notifyNew: true);
      }
    }
  }

  Future<void> connectAll() async {
    isSyncingAll = true;
    notifyListeners();
    try {
      final enabled = accounts.where((a) => a.enabled).toList();
      final imapList = enabled.where((a) => !isIceEmailAccount(a.email, a.host)).toList();
      final iceList = enabled.where((a) => isIceEmailAccount(a.email, a.host)).toList();

      // Connect IMAP accounts in batches of 4
      for (var i = 0; i < imapList.length; i += 4) {
        final end = (i + 4).clamp(0, imapList.length);
        await Future.wait(imapList.sublist(i, end).map((a) => connectAccount(a.id)));
      }

      // Connect ice.email accounts sequentially (1 by 1) to avoid rate limits
      var consecutiveTimeouts = 0;
      for (final acc in iceList) {
        if (consecutiveTimeouts >= 3) {
          _setStatus(acc.id, AccountConnectionStatus.error, 'ice.email unreachable — check VPN and tap Sync All.');
          continue;
        }
        await connectAccount(acc.id);
        final err = statuses[acc.id]?.error ?? '';
        if (err.toLowerCase().contains('timeout') || err.toLowerCase().contains('timed out')) {
          consecutiveTimeouts++;
        } else {
          consecutiveTimeouts = 0;
        }
      }
    } finally {
      isSyncingAll = false;
      notifyListeners();
    }
  }

  Future<void> connectAccount(String accountId) async {
    final idx = accounts.indexWhere((a) => a.id == accountId);
    if (idx == -1) return;
    final acc = accounts[idx];
    if (!acc.enabled) return;

    await disconnectAccount(accountId, markDisconnected: false);
    _setStatus(accountId, AccountConnectionStatus.connecting);

    final password = await _storage.getPassword(accountId);

    if (isIceEmailAccount(acc.email, acc.host)) {
      try {
        final ice = IceEmailClient(account: acc, password: password);
        await ice.login();
        _iceClients[accountId] = ice;
        _setStatus(accountId, AccountConnectionStatus.connected);
        await syncAccount(accountId, notifyNew: false);
      } catch (e) {
        _setStatus(accountId, AccountConnectionStatus.error, e.toString().replaceFirst('Exception: ', ''));
      }
      return;
    }

    try {
      final client = ImapClient(isLogEnabled: false);
      await client.connectToServer(acc.host, acc.port, isSecure: acc.secure).timeout(const Duration(seconds: 18));
      await client.login(acc.username.isNotEmpty ? acc.username : acc.email, password).timeout(const Duration(seconds: 15));
      await client.selectInbox();
      _imapClients[accountId] = client;
      _setStatus(accountId, AccountConnectionStatus.connected);
      await syncAccount(accountId, notifyNew: false);
    } catch (e) {
      _setStatus(accountId, AccountConnectionStatus.error, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> disconnectAccount(String accountId, {bool markDisconnected = true}) async {
    _iceClients.remove(accountId);
    final imap = _imapClients.remove(accountId);
    if (imap != null) {
      try {
        await imap.logout().timeout(const Duration(seconds: 2));
      } catch (_) {}
    }
    if (markDisconnected) {
      _setStatus(accountId, AccountConnectionStatus.disconnected);
    }
  }

  Future<void> syncAccount(String accountId, {bool notifyNew = true}) async {
    if (_syncingIds.contains(accountId)) return;
    final idx = accounts.indexWhere((a) => a.id == accountId);
    if (idx == -1) return;
    final acc = accounts[idx];

    _syncingIds.add(accountId);
    try {
      if (isIceEmailAccount(acc.email, acc.host)) {
        final ice = _iceClients[accountId];
        if (ice == null) {
          _syncingIds.remove(accountId);
          await connectAccount(accountId);
          return;
        }
        final fetched = await ice.fetchInbox();
        await _mergeMessages(fetched, notifyNew: notifyNew);
        _setStatus(accountId, AccountConnectionStatus.connected);
        return;
      }

      final client = _imapClients[accountId];
      if (client == null || !client.isConnected) {
        _syncingIds.remove(accountId);
        await connectAccount(accountId);
        return;
      }

      await client.selectInbox();
      final fetched = await client.fetchRecentMessages(messageCount: 15, criteria: 'BODY.PEEK[]');
      final parsed = <MailMessage>[];
      for (final m in fetched.messages) {
        final uidStr = '${m.uid ?? m.sequenceId ?? m.hashCode}';
        if (_hasMessage(accountId, uidStr)) continue;

        final fromAddr = m.from?.isNotEmpty == true ? m.from!.first : null;
        final fromName = (fromAddr?.personalName?.isNotEmpty == true)
            ? fromAddr!.personalName!
            : (fromAddr?.email ?? 'Unknown');
        final fromEmail = fromAddr?.email ?? '';
        final subject = m.decodeSubject() ?? '(No Subject)';
        final plain = m.decodeTextPlainPart() ?? '';
        final html = m.decodeTextHtmlPart() ?? '';
        final textBody = plain.isNotEmpty ? plain : stripHtml(html);
        final snippet = textBody.replaceAll(RegExp(r'\s+'), ' ').trim();
        final dateMs = (m.decodeDate() ?? DateTime.now()).millisecondsSinceEpoch;
        final extracted = extractOtpAndLinks(subject: subject, text: textBody, html: html);

        parsed.add(MailMessage(
          id: '$accountId:$uidStr',
          accountId: accountId,
          accountEmail: acc.email,
          accountLabel: acc.label.isNotEmpty ? acc.label : acc.email.split('@').first,
          accountColor: acc.colorValue,
          uid: uidStr,
          fromName: fromName,
          fromEmail: fromEmail,
          subject: subject,
          snippet: snippet.length > 180 ? snippet.substring(0, 180) : snippet,
          text: textBody.length > 20000 ? textBody.substring(0, 20000) : textBody,
          html: html.length > 120000 ? html.substring(0, 120000) : html,
          date: dateMs,
          read: m.isSeen,
          otpCode: extracted.otpCode,
          otpCodes: extracted.otpCodes,
          verifyLinks: extracted.verifyLinks,
          isVerification: extracted.isVerification,
        ));
      }
      await _mergeMessages(parsed, notifyNew: notifyNew);
      _setStatus(accountId, AccountConnectionStatus.connected);
    } catch (e) {
      _setStatus(accountId, AccountConnectionStatus.error, e.toString().replaceFirst('Exception: ', ''));
    } finally {
      _syncingIds.remove(accountId);
    }
  }

  bool _hasMessage(String accountId, String uid) {
    return messages.any((m) => m.accountId == accountId && m.uid == uid);
  }

  Future<void> _mergeMessages(List<MailMessage> incoming, {required bool notifyNew}) async {
    final added = <MailMessage>[];
    for (final msg in incoming) {
      if (!_hasMessage(msg.accountId, msg.uid)) {
        messages.add(msg);
        added.add(msg);
      }
    }
    if (added.isNotEmpty) {
      messages.sort((a, b) => b.date.compareTo(a.date));
      if (messages.length > 1000) {
        messages = messages.sublist(0, 1000);
      }
      await _storage.saveMessages(messages);
      notifyListeners();
      if (notifyNew) {
        for (final msg in added.take(3)) {
          unawaited(_showNotification(msg));
        }
      }
    }
  }

  Future<({bool ok, String message})> testConnection({
    required String email,
    required String password,
    required String host,
    required int port,
    required bool secure,
    String username = '',
  }) async {
    if (isIceEmailAccount(email, host)) {
      try {
        final dummy = EmailAccount(
          id: 'test',
          email: email.trim(),
          username: email.trim(),
          label: '',
          group: '',
          provider: 'Ice.email',
          host: 'ice.email',
          port: 443,
          secure: true,
          colorValue: 0xFF7C3AED,
          enabled: true,
          createdAt: 0,
        );
        final client = IceEmailClient(account: dummy, password: password);
        await client.login();
        final msgs = await client.fetchInbox();
        return (ok: true, message: 'Connected to ice.email (${msgs.length} messages)');
      } catch (e) {
        return (ok: false, message: e.toString().replaceFirst('Exception: ', ''));
      }
    }

    try {
      final client = ImapClient(isLogEnabled: false);
      await client.connectToServer(host.trim(), port, isSecure: secure).timeout(const Duration(seconds: 15));
      await client.login(username.isNotEmpty ? username.trim() : email.trim(), password).timeout(const Duration(seconds: 15));
      final box = await client.selectInbox();
      await client.logout().catchError((_) {});
      return (ok: true, message: 'Connected ($host:$port — ${box.messagesExists} messages)');
    } catch (e) {
      return (ok: false, message: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> addAccount({
    required String email,
    required String password,
    required String host,
    required int port,
    required bool secure,
    String username = '',
    String label = '',
    String group = 'General',
    String provider = 'Custom',
    int? colorValue,
  }) async {
    final id = _uuid.v4();
    final acc = EmailAccount(
      id: id,
      email: email.trim(),
      username: username.trim().isNotEmpty ? username.trim() : email.trim(),
      label: label.trim(),
      group: group.trim().isNotEmpty ? group.trim() : 'General',
      provider: provider,
      host: host.trim(),
      port: port,
      secure: secure,
      colorValue: colorValue ?? kAccountColors[accounts.length % kAccountColors.length],
      enabled: true,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    accounts.add(acc);
    statuses[id] = const AccountStatusInfo();
    await _storage.savePassword(id, password);
    await _storage.saveAccounts(accounts);
    notifyListeners();
    unawaited(connectAccount(id));
  }

  Future<int> bulkAddAccounts(String rawText, {String group = 'Bulk', String hostOverride = ''}) async {
    final lines = rawText.split(RegExp(r'\r?\n')).map((l) => l.trim()).where((l) => l.isNotEmpty && !l.startsWith('#'));
    final addedIds = <String>[];

    for (final line in lines) {
      var parts = line.split(':');
      if (parts.length < 2) parts = line.split(';');
      if (parts.length < 2) parts = line.split(',');
      if (parts.length < 2 || !parts[0].contains('@')) continue;

      final email = parts[0].trim();
      final password = parts[1].trim();
      var host = parts.length >= 3 && parts[2].trim().isNotEmpty ? parts[2].trim() : hostOverride.trim();
      var port = parts.length >= 4 ? (int.tryParse(parts[3].trim()) ?? 993) : 993;
      var secure = true;
      var provider = 'Custom';

      if (host.isEmpty) {
        final det = detectProvider(email);
        if (det != null) {
          host = det.host;
          port = det.port;
          secure = det.secure;
          provider = det.name;
        }
      }
      if (host.isEmpty) continue;

      final id = _uuid.v4();
      accounts.add(EmailAccount(
        id: id,
        email: email,
        username: email,
        label: '',
        group: group.isNotEmpty ? group : 'Bulk',
        provider: provider,
        host: host,
        port: port,
        secure: secure,
        colorValue: kAccountColors[accounts.length % kAccountColors.length],
        enabled: true,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
      statuses[id] = const AccountStatusInfo();
      await _storage.savePassword(id, password);
      addedIds.add(id);
    }

    if (addedIds.isNotEmpty) {
      await _storage.saveAccounts(accounts);
      notifyListeners();
      unawaited(connectAll());
    }
    return addedIds.length;
  }

  Future<void> toggleAccount(String id, bool enabled) async {
    final idx = accounts.indexWhere((a) => a.id == id);
    if (idx == -1) return;
    accounts[idx] = accounts[idx].copyWith(enabled: enabled);
    await _storage.saveAccounts(accounts);
    notifyListeners();
    if (enabled) {
      unawaited(connectAccount(id));
    } else {
      await disconnectAccount(id);
    }
  }

  Future<void> deleteAccount(String id) async {
    await disconnectAccount(id);
    accounts.removeWhere((a) => a.id == id);
    messages.removeWhere((m) => m.accountId == id);
    statuses.remove(id);
    await _storage.deletePassword(id);
    await _storage.saveAccounts(accounts);
    await _storage.saveMessages(messages);
    notifyListeners();
  }

  Future<void> markRead(String messageId, bool read) async {
    final idx = messages.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    messages[idx] = messages[idx].copyWith(read: read);
    await _storage.saveMessages(messages);
    notifyListeners();
  }

  Future<void> markAllRead() async {
    messages = messages.map((m) => m.copyWith(read: true)).toList();
    await _storage.saveMessages(messages);
    notifyListeners();
  }

  Future<void> deleteMessage(String messageId) async {
    messages.removeWhere((m) => m.id == messageId);
    await _storage.saveMessages(messages);
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings updated) async {
    final pollChanged = updated.pollIntervalSec != settings.pollIntervalSec;
    settings = updated;
    await _storage.saveSettings(settings);
    if (pollChanged) _startPoller();
    notifyListeners();
  }

  int get onlineCount => statuses.values.where((s) => s.status == AccountConnectionStatus.connected).length;
  int get unreadCount => messages.where((m) => !m.read).length;
  int get otpCount => messages.where((m) => m.otpCode != null).length;

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }
}
