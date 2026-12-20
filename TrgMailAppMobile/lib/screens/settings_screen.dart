import 'package:flutter/material.dart';
import '../i18n.dart';
import '../services/mail_engine.dart';

class SettingsScreen extends StatelessWidget {
  final MailEngine engine;
  final AppStrings s;

  const SettingsScreen({super.key, required this.engine, required this.s});

  @override
  Widget build(BuildContext context) {
    final settings = engine.settings;
    final cs = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          elevation: 0,
          color: cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              SwitchListTile(
                title: Text(s.notifications),
                value: settings.notificationsEnabled,
                onChanged: (v) => engine.updateSettings(settings.copyWith(notificationsEnabled: v)),
              ),
              SwitchListTile(
                title: Text(s.otpOnlyNotif),
                value: settings.otpOnlyNotifications,
                onChanged: (v) => engine.updateSettings(settings.copyWith(otpOnlyNotifications: v)),
              ),
              ListTile(
                title: Text(s.pollInterval),
                trailing: DropdownButton<int>(
                  value: settings.pollIntervalSec,
                  underline: const SizedBox.shrink(),
                  items: const [15, 30, 60, 120]
                      .map((sec) => DropdownMenuItem(value: sec, child: Text('${sec}s')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) engine.updateSettings(settings.copyWith(pollIntervalSec: v));
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          color: cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              ListTile(
                title: Text(s.theme),
                trailing: SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'dark', label: Text(s.darkTheme)),
                    ButtonSegment(value: 'light', label: Text(s.lightTheme)),
                  ],
                  selected: {settings.theme},
                  onSelectionChanged: (set) => engine.updateSettings(settings.copyWith(theme: set.first)),
                ),
              ),
              ListTile(
                title: Text(s.language),
                trailing: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'fa', label: Text('فارسی')),
                    ButtonSegment(value: 'en', label: Text('EN')),
                  ],
                  selected: {settings.language},
                  onSelectionChanged: (set) => engine.updateSettings(settings.copyWith(language: set.first)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          color: cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_user_rounded, color: Color(0xFF10B981), size: 20),
                    const SizedBox(width: 8),
                    Text(s.privacyTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(s.privacyDesc, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, height: 1.6)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
