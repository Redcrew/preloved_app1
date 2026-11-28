import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../unread_controller.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  final ValueListenable<int> tabIndex;
  final int myIndex;
  const MessagesScreen({super.key, required this.tabIndex, required this.myIndex});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Conversation>? _items;
  String? _error;
  String? _selectedId; // wide screens: list on the left, chat on the right
  Timer? _timer;

  bool get _active => widget.tabIndex.value == widget.myIndex;

  @override
  void initState() {
    super.initState();
    widget.tabIndex.addListener(_onTab);
    _load();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (_active) _load();
    });
  }

  void _onTab() {
    if (_active) _load();
  }

  @override
  void dispose() {
    widget.tabIndex.removeListener(_onTab);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await Api.getConversations();
      if (!mounted) return;
      setState(() {
        _items = d;
        _error = null;
      });
      UnreadController.refresh();
    } on ApiException catch (e) {
      if (mounted && _items == null) setState(() => _error = e.message);
    } catch (_) {
      if (mounted && _items == null) {
        setState(() => _error = 'Could not load your messages.');
      }
    }
  }

  Future<void> _open(Conversation c, bool wide) async {
    if (wide) {
      setState(() => _selectedId = c.id);
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(conversationId: c.id)),
    );
    if (mounted) _load();
  }

  Widget _list(bool wide) {
    final items = _items;
    if (items == null && _error == null) {
      return ListView(
        padding: const EdgeInsets.all(14),
        children: const [
          TileSkeleton(),
          SizedBox(height: 10),
          TileSkeleton(),
          SizedBox(height: 10),
          TileSkeleton(),
          SizedBox(height: 10),
          TileSkeleton(),
        ],
      );
    }
    if (items == null) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: 'No messages yet',
        message: 'Open an item you like and tap Message seller to start a chat.',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(14),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => FadeSlideIn(
          index: i,
          child: _ConversationTile(
            conversation: items[i],
            selected: wide && items[i].id == _selectedId,
            onTap: () => _open(items[i], wide),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 700;
          if (!wide) return _list(false);
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 340, child: _list(true)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: cardDecoration(context),
                        child: _selectedId == null
                            ? Center(
                                child: Text('Select a conversation',
                                    style: TextStyle(color: context.muted)),
                              )
                            : ChatPane(
                                key: ValueKey(_selectedId),
                                conversationId: _selectedId!,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Conversation conversation;
  final bool selected;
  final VoidCallback onTap;
  const _ConversationTile({
    required this.conversation,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = conversation.otherName;
    return Container(
      decoration: cardDecoration(context, radius: 18).copyWith(
        color: selected ? context.tint : context.card,
        border: Border.all(color: selected ? context.brand : context.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: context.tint,
                  child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                      style: TextStyle(
                          color: context.brand, fontWeight: FontWeight.w800, fontSize: 17)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontWeight: conversation.unread
                                        ? FontWeight.w900
                                        : FontWeight.w700)),
                          ),
                          if (conversation.unread)
                            Container(
                              width: 9,
                              height: 9,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: const BoxDecoration(
                                  color: kAccent, shape: BoxShape.circle),
                            ),
                          Text(formatChatTime(conversation.lastAt),
                              style: TextStyle(fontSize: 11.5, color: context.muted)),
                        ],
                      ),
                      Text(conversation.listingTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: context.muted)),
                      const SizedBox(height: 2),
                      Text(
                        conversation.lastMessage.isEmpty
                            ? 'No messages yet'
                            : conversation.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                conversation.unread ? FontWeight.w800 : FontWeight.w400),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
