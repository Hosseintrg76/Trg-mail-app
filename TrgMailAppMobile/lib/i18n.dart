// Bilingual Persian (RTL) & English (LTR) Strings for Trg Mail App Mobile

class AppStrings {
  final bool isFa;
  const AppStrings(this.isFa);

  String get appName => 'Trg Mail App';
  String get tagline => isFa ? 'مانیتور هوشمند و لحظه‌ای ایمیل و کدهای تایید' : 'Smart Real-Time Email & OTP Monitor';
  String get navFeed => isFa ? 'جریان زنده' : 'Live Feed';
  String get navOtp => isFa ? 'کدهای تایید' : 'OTP Codes';
  String get navAccounts => isFa ? 'ایمیل‌ها' : 'Accounts';
  String get navSettings => isFa ? 'تنظیمات' : 'Settings';

  String get online => isFa ? 'متصل' : 'Online';
  String get connecting => isFa ? 'در حال اتصال...' : 'Connecting...';
  String get error => isFa ? 'خطا' : 'Error';
  String get paused => isFa ? 'متوقف' : 'Paused';
  String get syncAll => isFa ? 'بروزرسانی' : 'Sync All';
  String get searchHint => isFa ? 'جستجو در کدها، فرستنده، موضوع یا ایمیل...' : 'Search codes, sender, subject, or mailbox...';
  String get allAccounts => isFa ? 'همه ایمیل‌ها' : 'All Accounts';

  String get addAccount => isFa ? 'افزودن ایمیل' : 'Add Email';
  String get bulkImport => isFa ? 'ورود گروهی (+۵۰)' : 'Bulk Import (50+)';
  String get loadFile => isFa ? 'انتخاب فایل TXT / CSV' : 'Pick TXT / CSV File';
  String get testConnection => isFa ? 'تست اتصال' : 'Test Connection';
  String get saveAndConnect => isFa ? 'ذخیره و اتصال' : 'Save & Connect';
  String get importAll => isFa ? 'افزودن و اتصال همه' : 'Import & Connect All';
  String get emailLabel => isFa ? 'آدرس ایمیل' : 'Email Address';
  String get passwordLabel => isFa ? 'رمز عبور (یا App Password)' : 'Password (or App Password)';
  String get imapHost => isFa ? 'سرور IMAP' : 'IMAP Host';
  String get imapPort => isFa ? 'پورت' : 'Port';
  String get groupLabel => isFa ? 'گروه' : 'Group';
  String get providerLabel => isFa ? 'سرویس‌دهنده' : 'Provider';

  String get copyCode => isFa ? 'کپی کد' : 'Copy Code';
  String get copied => isFa ? 'کپی شد!' : 'Copied!';
  String get detectedCode => isFa ? 'کد تایید استخراج‌شده' : 'Detected Verification Code';
  String get verifyLinks => isFa ? 'لینک‌های تایید' : 'Verification Links';
  String get htmlView => isFa ? 'نمایش گرافیکی' : 'HTML View';
  String get textView => isFa ? 'متن ساده' : 'Plain Text';
  String get noMessages => isFa ? 'هنوز پیامی دریافت نشده است' : 'No messages received yet';
  String get noOtp => isFa ? 'هنوز کد تاییدی دریافت نشده است' : 'No verification codes yet';
  String get noAccounts => isFa ? 'هنوز ایمیلی اضافه نکرده‌اید' : 'No email accounts added yet';
  String get addFirst => isFa ? 'افزودن اولین ایمیل' : 'Add Your First Email';

  String get notifications => isFa ? 'اعلان لحظه‌ای پیام‌ها' : 'Instant Push Notifications';
  String get otpOnlyNotif => isFa ? 'اعلان فقط برای کدهای تایید (OTP)' : 'OTP Codes Only Alerts';
  String get pollInterval => isFa ? 'بازه بررسی خودکار (ثانیه)' : 'Auto-Sync Interval (seconds)';
  String get theme => isFa ? 'تم برنامه' : 'Appearance Theme';
  String get darkTheme => isFa ? 'تاریک حرفه‌ای' : 'Obsidian Dark';
  String get lightTheme => isFa ? 'روشن مدرن' : 'Crisp Light';
  String get language => isFa ? 'زبان برنامه' : 'Language';
  String get privacyTitle => isFa ? 'امنیت و ذخیره‌سازی محلی' : 'Local Security & Privacy';
  String get privacyDesc => isFa
      ? 'تمام ایمیل‌ها و رمزهای عبور شما ۱۰۰٪ روی گوشی خودتان ذخیره شده و با کلید امن سیستم‌عامل (Android Keystore / iOS Keychain) رمزنگاری می‌شوند.'
      : 'All accounts and passwords are stored 100% locally on your device using Android Keystore / iOS Keychain encryption.';
}
