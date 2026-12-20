import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../i18n.dart';
import '../models/mail_models.dart';
import '../services/mail_engine.dart';
import '../services/providers.dart';

class AccountsScreen extends StatelessWidget {
  final MailEngine engine;
  final AppStrings s;

  const AccountsScreen({super.key, required this.engine, required this.s});

  void _openAddSheet(BuildContext context, {bool bulk = false}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddAccountSheet(engine: engine, s: s, initialBulk: bulk),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accounts = engine.accounts;

    return Column(
      children: [
        // Top Stats & Quick Actions
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openAddSheet(context, bulk: false),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(s.addAccount),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openAddSheet(context, bulk: true),
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: Text(s.bulkImport),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: accounts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.mark_email_unread_rounded, size: 56, color: cs.primary.withOpacity(0.6)),
                      const SizedBox(height: 12),
                      Text(s.noAccounts, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _openAddSheet(context),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(s.addFirst),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                  itemCount: accounts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final acc = accounts[i];
                    final st = engine.statuses[acc.id] ?? const AccountStatusInfo();
                    final statusColor = st.status == AccountConnectionStatus.connected
                        ? const Color(0xFF10B981)
                        : st.status == AccountConnectionStatus.error
                            ? const Color(0xFFF43F5E)
                            : st.status == AccountConnectionStatus.connecting
                                ? const Color(0xFFF59E0B)
                                : Colors.grey;
                    final statusLabel = st.status == AccountConnectionStatus.connected
                        ? s.online
                        : st.status == AccountConnectionStatus.error
                            ? s.error
                            : st.status == AccountConnectionStatus.connecting
                                ? s.connecting
                                : s.paused;

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cs.outlineVariant.withOpacity(0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: Color(acc.colorValue),
                                radius: 18,
                                child: Text(
                                  (acc.label.isNotEmpty ? acc.label : acc.email)[0].toUpperCase(),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      acc.email,
                                      textDirection: TextDirection.ltr,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                    ),
                                    Text(
                                      '${acc.host}:${acc.port} • ${acc.group}',
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(statusLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (st.error != null) ...[
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0x22F43F5E),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(st.error!, style: const TextStyle(fontSize: 11.5, color: Color(0xFFF43F5E))),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Switch(
                                value: acc.enabled,
                                onChanged: (v) => engine.toggleAccount(acc.id, v),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.refresh_rounded, size: 20),
                                onPressed: () => engine.syncAccount(acc.id),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Color(0xFFF43F5E)),
                                onPressed: () => engine.deleteAccount(acc.id),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _AddAccountSheet extends StatefulWidget {
  final MailEngine engine;
  final AppStrings s;
  final bool initialBulk;

  const _AddAccountSheet({required this.engine, required this.s, required this.initialBulk});

  @override
  State<_AddAccountSheet> createState() => _AddAccountSheetState();
}

class _AddAccountSheetState extends State<_AddAccountSheet> {
  late bool _isBulk;
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _hostCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '993');
  final _groupCtrl = TextEditingController(text: 'General');
  final _bulkCtrl = TextEditingController();
  bool _secure = true;
  bool _busy = false;
  String? _testMsg;
  bool _testOk = false;

  @override
  void initState() {
    super.initState();
    _isBulk = widget.initialBulk;
    _emailCtrl.addListener(() {
      final det = detectProvider(_emailCtrl.text);
      if (det != null) {
        _hostCtrl.text = det.host;
        _portCtrl.text = det.port.toString();
        _secure = det.secure;
      }
    });
  }

  Future<void> _pickFile() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['txt', 'csv']);
    if (res != null && res.files.single.path != null) {
      final content = await File(res.files.single.path!).readAsString();
      setState(() => _bulkCtrl.text = content);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: false, label: Text(s.addAccount)),
                ButtonSegment(value: true, label: Text(s.bulkImport)),
              ],
              selected: {_isBulk},
              onSelectionChanged: (set) => setState(() => _isBulk = set.first),
            ),
            const SizedBox(height: 14),
            if (!_isBulk) ...[
              TextField(
                controller: _emailCtrl,
                textDirection: TextDirection.ltr,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: s.emailLabel, border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passCtrl,
                textDirection: TextDirection.ltr,
                obscureText: true,
                decoration: InputDecoration(labelText: s.passwordLabel, border: const OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _hostCtrl,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(labelText: s.imapHost, border: const OutlineInputBorder()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _portCtrl,
                      textDirection: TextDirection.ltr,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: s.imapPort, border: const OutlineInputBorder()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _groupCtrl,
                decoration: InputDecoration(labelText: s.groupLabel, border: const OutlineInputBorder()),
              ),
              if (_testMsg != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _testOk ? const Color(0x2210B981) : const Color(0x22F43F5E),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _testMsg!,
                    style: TextStyle(color: _testOk ? const Color(0xFF10B981) : const Color(0xFFF43F5E), fontSize: 12.5),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              setState(() {
                                _busy = true;
                                _testMsg = null;
                              });
                              final res = await widget.engine.testConnection(
                                email: _emailCtrl.text,
                                password: _passCtrl.text,
                                host: _hostCtrl.text,
                                port: int.tryParse(_portCtrl.text) ?? 993,
                                secure: _secure,
                              );
                              setState(() {
                                _busy = false;
                                _testOk = res.ok;
                                _testMsg = res.message;
                              });
                            },
                      child: Text(s.testConnection),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) return;
                              setState(() => _busy = true);
                              await widget.engine.addAccount(
                                email: _emailCtrl.text,
                                password: _passCtrl.text,
                                host: _hostCtrl.text.trim().isNotEmpty ? _hostCtrl.text : (detectProvider(_emailCtrl.text)?.host ?? ''),
                                port: int.tryParse(_portCtrl.text) ?? 993,
                                secure: _secure,
                                group: _groupCtrl.text,
                              );
                              if (mounted) Navigator.pop(context);
                            },
                      child: Text(s.saveAndConnect),
                    ),
                  ),
                ],
              ),
            ] else ...[
              OutlinedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.folder_open_rounded),
                label: Text(s.loadFile),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bulkCtrl,
                textDirection: TextDirection.ltr,
                maxLines: 7,
                decoration: const InputDecoration(
                  hintText: 'email:password\nemail:password:imap_host:993',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy
                    ? null
                    : () async {
                        setState(() => _busy = true);
                        await widget.engine.bulkAddAccounts(_bulkCtrl.text);
                        if (mounted) Navigator.pop(context);
                      },
                child: Text(s.importAll),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
