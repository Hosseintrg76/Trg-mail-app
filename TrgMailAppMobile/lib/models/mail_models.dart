// Models for Trg Mail App (Android & iOS)

enum AccountConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error,
}

class EmailAccount {
  final String id;
  final String email;
  final String username;
  final String label;
  final String group;
  final String provider;
  final String host;
  final int port;
  final bool secure;
  final int colorValue;
  final bool enabled;
  final int createdAt;

  const EmailAccount({
    required this.id,
    required this.email,
    required this.username,
    required this.label,
    required this.group,
    required this.provider,
    required this.host,
    required this.port,
    required this.secure,
    required this.colorValue,
    required this.enabled,
    required this.createdAt,
  });

  EmailAccount copyWith({
    String? email,
    String? username,
    String? label,
    String? group,
    String? provider,
    String? host,
    int? port,
    bool? secure,
    int? colorValue,
    bool? enabled,
  }) {
    return EmailAccount(
      id: id,
      email: email ?? this.email,
      username: username ?? this.username,
      label: label ?? this.label,
      group: group ?? this.group,
      provider: provider ?? this.provider,
      host: host ?? this.host,
      port: port ?? this.port,
      secure: secure ?? this.secure,
      colorValue: colorValue ?? this.colorValue,
      enabled: enabled ?? this.enabled,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'username': username,
        'label': label,
        'group': group,
        'provider': provider,
        'host': host,
        'port': port,
        'secure': secure,
        'colorValue': colorValue,
        'enabled': enabled,
        'createdAt': createdAt,
      };

  factory EmailAccount.fromJson(Map<String, dynamic> json) => EmailAccount(
        id: json['id'] as String,
        email: json['email'] as String,
        username: (json['username'] as String?) ?? (json['email'] as String),
        label: (json['label'] as String?) ?? '',
        group: (json['group'] as String?) ?? 'General',
        provider: (json['provider'] as String?) ?? 'Custom',
        host: (json['host'] as String?) ?? '',
        port: (json['port'] as int?) ?? 993,
        secure: (json['secure'] as bool?) ?? true,
        colorValue: (json['colorValue'] as int?) ?? 0xFF6366F1,
        enabled: (json['enabled'] as bool?) ?? true,
        createdAt: (json['createdAt'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
      );
}

class AccountStatusInfo {
  final AccountConnectionStatus status;
  final String? error;
  final int? lastSync;

  const AccountStatusInfo({
    this.status = AccountConnectionStatus.disconnected,
    this.error,
    this.lastSync,
  });
}

class MailMessage {
  final String id;
  final String accountId;
  final String accountEmail;
  final String accountLabel;
  final int accountColor;
  final String uid;
  final String fromName;
  final String fromEmail;
  final String subject;
  final String snippet;
  final String text;
  final String html;
  final int date;
  final bool read;
  final String? otpCode;
  final List<String> otpCodes;
  final List<String> verifyLinks;
  final bool isVerification;

  const MailMessage({
    required this.id,
    required this.accountId,
    required this.accountEmail,
    required this.accountLabel,
    required this.accountColor,
    required this.uid,
    required this.fromName,
    required this.fromEmail,
    required this.subject,
    required this.snippet,
    required this.text,
    required this.html,
    required this.date,
    required this.read,
    this.otpCode,
    this.otpCodes = const [],
    this.verifyLinks = const [],
    this.isVerification = false,
  });

  MailMessage copyWith({bool? read}) => MailMessage(
        id: id,
        accountId: accountId,
        accountEmail: accountEmail,
        accountLabel: accountLabel,
        accountColor: accountColor,
        uid: uid,
        fromName: fromName,
        fromEmail: fromEmail,
        subject: subject,
        snippet: snippet,
        text: text,
        html: html,
        date: date,
        read: read ?? this.read,
        otpCode: otpCode,
        otpCodes: otpCodes,
        verifyLinks: verifyLinks,
        isVerification: isVerification,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'accountId': accountId,
        'accountEmail': accountEmail,
        'accountLabel': accountLabel,
        'accountColor': accountColor,
        'uid': uid,
        'fromName': fromName,
        'fromEmail': fromEmail,
        'subject': subject,
        'snippet': snippet,
        'text': text,
        'html': html,
        'date': date,
        'read': read,
        'otpCode': otpCode,
        'otpCodes': otpCodes,
        'verifyLinks': verifyLinks,
        'isVerification': isVerification,
      };

  factory MailMessage.fromJson(Map<String, dynamic> json) => MailMessage(
        id: json['id'] as String,
        accountId: json['accountId'] as String,
        accountEmail: json['accountEmail'] as String,
        accountLabel: (json['accountLabel'] as String?) ?? '',
        accountColor: (json['accountColor'] as int?) ?? 0xFF6366F1,
        uid: (json['uid'] as String?) ?? '',
        fromName: (json['fromName'] as String?) ?? 'Unknown',
        fromEmail: (json['fromEmail'] as String?) ?? '',
        subject: (json['subject'] as String?) ?? '(No Subject)',
        snippet: (json['snippet'] as String?) ?? '',
        text: (json['text'] as String?) ?? '',
        html: (json['html'] as String?) ?? '',
        date: (json['date'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
        read: (json['read'] as bool?) ?? false,
        otpCode: json['otpCode'] as String?,
        otpCodes: List<String>.from((json['otpCodes'] as List?) ?? const []),
        verifyLinks: List<String>.from((json['verifyLinks'] as List?) ?? const []),
        isVerification: (json['isVerification'] as bool?) ?? false,
      );
}

class AppSettings {
  final String language; // 'fa' | 'en'
  final String theme; // 'dark' | 'light'
  final bool notificationsEnabled;
  final bool otpOnlyNotifications;
  final int pollIntervalSec;
  final bool autoConnectOnStart;

  const AppSettings({
    this.language = 'fa',
    this.theme = 'dark',
    this.notificationsEnabled = true,
    this.otpOnlyNotifications = false,
    this.pollIntervalSec = 30,
    this.autoConnectOnStart = true,
  });

  AppSettings copyWith({
    String? language,
    String? theme,
    bool? notificationsEnabled,
    bool? otpOnlyNotifications,
    int? pollIntervalSec,
    bool? autoConnectOnStart,
  }) {
    return AppSettings(
      language: language ?? this.language,
      theme: theme ?? this.theme,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      otpOnlyNotifications: otpOnlyNotifications ?? this.otpOnlyNotifications,
      pollIntervalSec: pollIntervalSec ?? this.pollIntervalSec,
      autoConnectOnStart: autoConnectOnStart ?? this.autoConnectOnStart,
    );
  }

  Map<String, dynamic> toJson() => {
        'language': language,
        'theme': theme,
        'notificationsEnabled': notificationsEnabled,
        'otpOnlyNotifications': otpOnlyNotifications,
        'pollIntervalSec': pollIntervalSec,
        'autoConnectOnStart': autoConnectOnStart,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        language: (json['language'] as String?) ?? 'fa',
        theme: (json['theme'] as String?) ?? 'dark',
        notificationsEnabled: (json['notificationsEnabled'] as bool?) ?? true,
        otpOnlyNotifications: (json['otpOnlyNotifications'] as bool?) ?? false,
        pollIntervalSec: (json['pollIntervalSec'] as int?) ?? 30,
        autoConnectOnStart: (json['autoConnectOnStart'] as bool?) ?? true,
      );
}
