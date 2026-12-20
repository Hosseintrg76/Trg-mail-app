import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' as intl;
import '../i18n.dart';
import '../models/mail_models.dart';
import '../services/mail_engine.dart';
import 'message_detail_screen.dart';

class LiveFeedScreen extends StatefulWidget {
  final MailEngine engine;
  final AppStrings s;
  final bool otpOnly;

  const LiveFeedScreen({
    super.key,
    required this.engine,
    required this.s,
    this.otpOnly = false,
  });

  @override
  State<LiveFeedScreen> createState() => _LiveFeedScreenState();
}

class _LiveFeedScreenState extends State<LiveFeedScreen> {
  String _search = '';
  String? _selectedAccountId;

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${widget.s.copied} $code'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _formatTime(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final time = intl.DateFormat('HH:mm:ss').format(dt);
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return time;
    }
    return '${intl.DateFormat('MM/dd').format(dt)} $time';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final cs = Theme.of(context).colorScheme;
    final q = _search.trim().toLowerCase();

    final filtered = widget.engine.messages.where((m) {
      if (widget.otpOnly && m.otpCode == null && !m.isVerification) return false;
      if (_selectedAccountId != null && m.accountId != _selectedAccountId) return false;
      if (q.isNotEmpty) {
        return (m.otpCode?.toLowerCase().contains(q) ?? false) ||
            m.subject.toLowerCase().contains(q) ||
            m.fromName.toLowerCase().contains(q) ||
            m.accountEmail.toLowerCase().contains(q) ||
            m.snippet.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Column(
      children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
          child: TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: InputDecoration(
              hintText: s.searchHint,
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              isDense: true,
              filled: true,
              fillColor: cs.surfaceContainerHighest.withOpacity(0.55),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),

        // Account Filter Chips
        if (widget.engine.accounts.isNotEmpty)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    label: Text('${s.allAccounts} (${widget.engine.accounts.length})'),
                    selected: _selectedAccountId == null,
                    onSelected: (_) => setState(() => _selectedAccountId = null),
                  ),
                ),
                ...widget.engine.accounts.map((acc) {
                  final st = widget.engine.statuses[acc.id]?.status;
                  final dotColor = st == AccountConnectionStatus.connected
                      ? const Color(0xFF10B981)
                      : st == AccountConnectionStatus.error
                          ? const Color(0xFFF43F5E)
                          : const Color(0xFFF59E0B);
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: dotColor, radius: 4),
                      label: Text(acc.label.isNotEmpty ? acc.label : acc.email),
                      selected: _selectedAccountId == acc.id,
                      onSelected: (_) => setState(() => _selectedAccountId = acc.id),
                    ),
                  );
                }),
              ],
            ),
          ),

        const SizedBox(height: 6),

        // Messages List
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => widget.engine.connectAll(),
            child: filtered.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 90),
                      Icon(
                        widget.otpOnly ? Icons.vpn_key_rounded : Icons.inbox_rounded,
                        size: 56,
                        color: cs.primary.withOpacity(0.6),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          widget.otpOnly ? s.noOtp : s.noMessages,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final msg = filtered[idx];
                      return _MessageCard(
                        msg: msg,
                        s: s,
                        timeText: _formatTime(msg.date),
                        onCopyOtp: msg.otpCode != null ? () => _copyCode(msg.otpCode!) : null,
                        onTap: () {
                          widget.engine.markRead(msg.id, true);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MessageDetailScreen(
                                message: msg,
                                engine: widget.engine,
                                s: s,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class _MessageCard extends StatelessWidget {
  final MailMessage msg;
  final AppStrings s;
  final String timeText;
  final VoidCallback? onCopyOtp;
  final VoidCallback onTap;

  const _MessageCard({
    required this.msg,
    required this.s,
    required this.timeText,
    required this.onCopyOtp,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: !msg.read ? cs.primary.withOpacity(0.5) : cs.outlineVariant.withOpacity(0.35),
              width: !msg.read ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Color(msg.accountColor).withOpacity(0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(color: Color(msg.accountColor), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 190),
                          child: Text(
                            msg.accountEmail,
                            overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    timeText,
                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                msg.fromName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: cs.primary),
              ),
              const SizedBox(height: 2),
              Text(
                msg.subject,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: msg.read ? FontWeight.w600 : FontWeight.w800,
                ),
              ),
              if (msg.snippet.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  msg.snippet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, height: 1.4),
                ),
              ],
              if (msg.otpCode != null) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: onCopyOtp,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        colors: [Color(0x2610B981), Color(0x1F06B6D4)],
                      ),
                      border: Border.all(color: const Color(0x6610B981)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.vpn_key_rounded, size: 18, color: Color(0xFF10B981)),
                        const SizedBox(width: 8),
                        Text(
                          msg.otpCode!,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.5,
                            color: Color(0xFF10B981),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.copy_rounded, size: 13, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                s.copyCode,
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
