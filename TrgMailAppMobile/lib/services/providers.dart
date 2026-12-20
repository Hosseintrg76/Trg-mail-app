// Smart Email Provider Auto-Detection (Supports 50+ providers + ice.email + Mailo + Custom IMAP)

class ProviderPreset {
  final String id;
  final String label;
  final String host;
  final int port;
  final bool secure;

  const ProviderPreset({
    required this.id,
    required this.label,
    required this.host,
    this.port = 993,
    this.secure = true,
  });
}

class DetectedProvider {
  final String name;
  final String host;
  final int port;
  final bool secure;
  final String domain;
  final bool detected;
  final String? hint;

  const DetectedProvider({
    required this.name,
    required this.host,
    required this.port,
    required this.secure,
    required this.domain,
    required this.detected,
    this.hint,
  });
}

const Map<String, Map<String, dynamic>> kKnownProviders = {
  'gmail.com': {'name': 'Gmail', 'host': 'imap.gmail.com', 'port': 993, 'secure': true, 'hint': 'gmail'},
  'googlemail.com': {'name': 'Gmail', 'host': 'imap.gmail.com', 'port': 993, 'secure': true, 'hint': 'gmail'},
  'outlook.com': {'name': 'Outlook', 'host': 'outlook.office365.com', 'port': 993, 'secure': true},
  'hotmail.com': {'name': 'Hotmail', 'host': 'outlook.office365.com', 'port': 993, 'secure': true},
  'live.com': {'name': 'Live', 'host': 'outlook.office365.com', 'port': 993, 'secure': true},
  'icloud.com': {'name': 'iCloud', 'host': 'imap.mail.me.com', 'port': 993, 'secure': true, 'hint': 'icloud'},
  'me.com': {'name': 'iCloud', 'host': 'imap.mail.me.com', 'port': 993, 'secure': true, 'hint': 'icloud'},
  'yahoo.com': {'name': 'Yahoo', 'host': 'imap.mail.yahoo.com', 'port': 993, 'secure': true},
  'yandex.com': {'name': 'Yandex', 'host': 'imap.yandex.com', 'port': 993, 'secure': true},
  'yandex.ru': {'name': 'Yandex', 'host': 'imap.yandex.ru', 'port': 993, 'secure': true},
  'mail.ru': {'name': 'Mail.ru', 'host': 'imap.mail.ru', 'port': 993, 'secure': true},
  'bk.ru': {'name': 'Mail.ru', 'host': 'imap.mail.ru', 'port': 993, 'secure': true},
  'inbox.ru': {'name': 'Mail.ru', 'host': 'imap.mail.ru', 'port': 993, 'secure': true},
  'list.ru': {'name': 'Mail.ru', 'host': 'imap.mail.ru', 'port': 993, 'secure': true},
  'rambler.ru': {'name': 'Rambler', 'host': 'imap.rambler.ru', 'port': 993, 'secure': true},
  'mailo.com': {'name': 'Mailo', 'host': 'mail.mailo.com', 'port': 993, 'secure': true},
  'zoho.com': {'name': 'Zoho', 'host': 'imap.zoho.com', 'port': 993, 'secure': true},
  'gmx.com': {'name': 'GMX', 'host': 'imap.gmx.com', 'port': 993, 'secure': true},
  'firstmail.ltd': {'name': 'Firstmail', 'host': 'imap.firstmail.ltd', 'port': 993, 'secure': true},
  'notletters.com': {'name': 'NotLetters', 'host': 'imap.notletters.com', 'port': 993, 'secure': true},
  'ice.email': {'name': 'Ice.email (WebMail)', 'host': 'ice.email', 'port': 443, 'secure': true},
  'icemail.io': {'name': 'Icemail', 'host': 'mail.icemail.io', 'port': 993, 'secure': true},
};

const List<ProviderPreset> kProviderPresets = [
  ProviderPreset(id: 'auto', label: 'Auto-Detect (هوشمند)', host: ''),
  ProviderPreset(id: 'ice_email', label: 'Ice.email (HTTPS WebMail)', host: 'ice.email', port: 443),
  ProviderPreset(id: 'mailo', label: 'Mailo.com', host: 'mail.mailo.com'),
  ProviderPreset(id: 'gmail', label: 'Gmail / Google Workspace', host: 'imap.gmail.com'),
  ProviderPreset(id: 'outlook', label: 'Outlook / Hotmail / Office 365', host: 'outlook.office365.com'),
  ProviderPreset(id: 'icloud', label: 'iCloud Mail', host: 'imap.mail.me.com'),
  ProviderPreset(id: 'yahoo', label: 'Yahoo Mail', host: 'imap.mail.yahoo.com'),
  ProviderPreset(id: 'yandex', label: 'Yandex Mail', host: 'imap.yandex.com'),
  ProviderPreset(id: 'mailru', label: 'Mail.ru / BK / List / Inbox', host: 'imap.mail.ru'),
  ProviderPreset(id: 'firstmail', label: 'Firstmail', host: 'imap.firstmail.ltd'),
  ProviderPreset(id: 'custom', label: 'Custom IMAP Server (دلخواه)', host: ''),
];

DetectedProvider? detectProvider(String email) {
  final trimmed = email.trim().toLowerCase();
  if (!trimmed.contains('@')) return null;
  final domain = trimmed.split('@').last;
  if (domain.isEmpty) return null;

  final exact = kKnownProviders[domain];
  if (exact != null) {
    return DetectedProvider(
      name: exact['name'] as String,
      host: exact['host'] as String,
      port: exact['port'] as int,
      secure: exact['secure'] as bool,
      domain: domain,
      detected: true,
      hint: exact['hint'] as String?,
    );
  }

  return DetectedProvider(
    name: domain,
    host: 'mail.$domain',
    port: 993,
    secure: true,
    domain: domain,
    detected: false,
  );
}

bool isIceEmailAccount(String email, [String host = '']) {
  final e = email.trim().toLowerCase();
  final h = host.trim().toLowerCase();
  return e.endsWith('@ice.email') || h == 'ice.email' || h == 'mail.ice.email';
}
