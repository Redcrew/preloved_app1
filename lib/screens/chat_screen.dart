import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../unread_controller.dart';
import 'listing_detail_screen.dart';

/// Full-screen chat (used on phones / narrow windows).
class ChatScreen extends StatelessWidget {
  final String conversationId;
  const ChatScreen({super.key, required this.conversationId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ChatPane(key: ValueKey(conversationId), conversationId: conversationId),
        ),
      ),
    );
  }
}

/// The conversation itself: header, messages and the input box.
/// Refreshes every few seconds so new messages appear without reloading.
class ChatPane extends StatefulWidget {
  final String conversationId;
  const ChatPane({super.key, required this.conversationId});

  @override
  State<ChatPane> createState() => _ChatPaneState();
}

class _ChatPaneState extends State<ChatPane> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _timer;
  ChatThread? _thread;
  String? _error;
  bool _sending = false;
  int _lastCount = -1;

  String get _me => (Api.currentUser?['id'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final t = await Api.getThread(widget.conversationId);
      if (!mounted) return;
      final changed = t.messages.length != _lastCount;
      setState(() {
        _thread = t;
        _error = null;
      });
      if (changed) {
        _lastCount = t.messages.length;
        _scrollToEnd();
        UnreadController.refresh();
      }
    } on ApiException catch (e) {
      if (mounted && _thread == null) setState(() => _error = e.message);
    } catch (_) {
      if (mounted && _thread == null) setState(() => _error = 'Could not load the chat.');
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await Api.sendMessage(widget.conversationId, text);
      _input.clear();
      await _load();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Could not send the message.');
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _viewItem(String listingId) async {
    try {
      final l = await Api.getListing(listingId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l)),
      );
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Could not open the item.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _thread;
    if (t == null) {
      return Center(
        child: _error != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              )
            : const CircularProgressIndicator(),
      );
    }

    final other = t.info.otherName;
    return Column(
      children: [
        // ---------- Header ----------
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          decoration: BoxDecoration(
            color: context.card,
            border: Border(bottom: BorderSide(color: context.line)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: context.tint,
                child: Text(other.isEmpty ? '?' : other[0].toUpperCase(),
                    style: TextStyle(color: context.brand, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(other,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(t.info.listingTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: context.muted)),
                  ],
                ),
              ),
              if (t.info.listingId.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _viewItem(t.info.listingId),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('View item'),
                ),
            ],
          ),
        ),

        // ---------- Messages ----------
        Expanded(
          child: t.messages.isEmpty
              ? Center(
                  child: Text('Say hi 👋 and agree on a time and a public place.',
                      style: TextStyle(color: context.muted)),
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: t.messages.length,
                  itemBuilder: (_, i) => _Bubble(
                    message: t.messages[i],
                    mine: t.messages[i].senderId == _me,
                  ),
                ),
        ),

        // ---------- Input ----------
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            color: context.card,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    maxLength: 1000,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: 'Message $other',
                      counterText: '',
                      filled: true,
                      fillColor: context.field,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  const _Bubble({required this.message, required this.mine});

  @override
  Widget build(BuildContext context) {
    final bg = mine ? (context.isDark ? kBrandDark : kBrand) : context.card;
    final fg = mine ? Colors.white : context.ink;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: bg,
            border: mine ? null : Border.all(color: context.line),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 4),
              bottomRight: Radius.circular(mine ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(message.text,
                    style: TextStyle(color: fg, height: 1.35, fontSize: 15)),
              ),
              const SizedBox(height: 3),
              Text(formatChatTime(message.createdAt),
                  style: TextStyle(
                      fontSize: 10.5, color: fg.withValues(alpha: 0.7))),
            ],
          ),
        ),
      ),
    );
  }
}
