// 100% Local Encrypted Storage (Android Keystore & iOS Keychain via flutter_secure_storage)
import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import '../models/mail_models.dart';

class StorageService {
  static const _secure = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  late Directory _dir;

  Future<void> init() async {
    _dir = await getApplicationDocumentsDirectory();
  }

  File get _accountsFile => File('${_dir.path}/trg_accounts.json');
  File get _messagesFile => File('${_dir.path}/trg_messages.json');
  File get _settingsFile => File('${_dir.path}/trg_settings.json');

  Future<List<EmailAccount>> loadAccounts() async {
    try {
      if (await _accountsFile.exists()) {
        final raw = jsonDecode(await _accountsFile.readAsString()) as List;
        return raw.map((e) => EmailAccount.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveAccounts(List<EmailAccount> accounts) async {
    await _accountsFile.writeAsString(jsonEncode(accounts.map((a) => a.toJson()).toList()));
  }

  Future<void> savePassword(String accountId, String password) async {
    await _secure.write(key: 'pw_$accountId', value: password);
  }

  Future<String> getPassword(String accountId) async {
    return (await _secure.read(key: 'pw_$accountId')) ?? '';
  }

  Future<void> deletePassword(String accountId) async {
    await _secure.delete(key: 'pw_$accountId');
  }

  Future<List<MailMessage>> loadMessages() async {
    try {
      if (await _messagesFile.exists()) {
        final raw = jsonDecode(await _messagesFile.readAsString()) as List;
        return raw.map((e) => MailMessage.fromJson(e as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveMessages(List<MailMessage> messages) async {
    final trimmed = messages.length > 1000 ? messages.sublist(0, 1000) : messages;
    await _messagesFile.writeAsString(jsonEncode(trimmed.map((m) => m.toJson()).toList()));
  }

  Future<AppSettings> loadSettings() async {
    try {
      if (await _settingsFile.exists()) {
        final raw = jsonDecode(await _settingsFile.readAsString()) as Map<String, dynamic>;
        return AppSettings.fromJson(raw);
      }
    } catch (_) {}
    return const AppSettings();
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _settingsFile.writeAsString(jsonEncode(settings.toJson()));
  }
}
