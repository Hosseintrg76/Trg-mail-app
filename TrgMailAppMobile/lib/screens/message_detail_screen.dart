import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' as intl;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../i18n.dart';
import '../models/mail_models.dart';
import '../services/mail_engine.dart';

class MessageDetailScreen extends StatefulWidget {
  final MailMessage message;
  final MailEngine engine;
  final AppStrings s;

  const MessageDetailScreen({
    super.key,
    required this.message,
    required this.engine,
    required this.s,
  });

  @override
  State<MessageDetailScreen> createState() => _MessageDetailScreenState();
}

class _MessageDetailScreenState extends State<MessageDetailScreen> {
  bool _showHtml = true;
  WebViewController? _webController;

  @override
  void initState() {
    super.initState();
    if (widget.message.html.trim().isNotEmpty) {
      _webController = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.disabled)
        ..loadHtmlString(widget.message.html);
    } else {
      _showHtml = false;
    }
  }

  void _copy(String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.s.copied} $value'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    final s = widget.s;
    final cs = Theme.of(context).colorScheme;
    final hasHtml = msg.html.trim().isNotEmpty;
    final formattedDate = intl.DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(msg.date));

    return Scaffold(
      appBar: AppBar(
        title: Text(msg.accountLabel, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFF43F5E)),
            onPressed: () async {
              await widget.engine.deleteMessage(msg.id);
              if (mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              border: Border(bottom: BorderSide(color: cs.outlineVariant.withOpacity(0.3))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  msg.subject,
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    Text('${msg.fromName} (${msg.fromEmail})', style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                    Text(formattedDate, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  ],
                ),
                if (msg.otpCodes.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(colors: [Color(0x2E10B981), Color(0x267C3AED)]),
                      border: Border.all(color: const Color(0x7710B981)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.detectedCode, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
                              const SizedBox(height: 2),
                              SelectableText(
                                msg.otpCodes.first,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 3.5,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                          onPressed: () => _copy(msg.otpCodes.first),
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: Text(s.copyCode),
                        ),
                      ],
                    ),
                  ),
                ],
                if (msg.verifyLinks.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (var i = 0; i < msg.verifyLinks.length; i++)
                        ActionChip(
                          avatar: const Icon(Icons.open_in_new_rounded, size: 15),
                          label: Text('${s.verifyLinks} #${i + 1}'),
                          onPressed: () => launchUrl(Uri.parse(msg.verifyLinks[i]), mode: LaunchMode.externalApplication),
                        ),
                    ],
                  ),
                ],
                if (hasHtml) ...[
                  const SizedBox(height: 10),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: true, label: Text(s.htmlView)),
                      ButtonSegment(value: false, label: Text(s.textView)),
                    ],
                    selected: {_showHtml},
                    onSelectionChanged: (set) => setState(() => _showHtml = set.first),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _showHtml && _webController != null
                ? WebViewWidget(controller: _webController!)
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(
                      msg.text.isNotEmpty ? msg.text : msg.snippet,
                      style: const TextStyle(fontSize: 14, height: 1.7),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
