import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import 'ar_preview_screen.dart';
import 'chat_screen.dart';

class ListingDetailScreen extends StatefulWidget {
  final Listing listing;
  const ListingDetailScreen({super.key, required this.listing});

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  static const _amber = Color(0xFFF5A524);
  static const _green = Color(0xFF2FA46A);
  static const _grey = Color(0xFF6F8A99);
  static const _red = Color(0xFFE5484D);

  late Listing _l;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _l = widget.listing;
    _refresh();
  }

  String get _me => (Api.currentUser?['id'] ?? '').toString();
  bool get _mine => _l.sellerId == _me;
  bool get _iAmBuyer => _l.buyerId.isNotEmpty && _l.buyerId == _me;
  bool get _available => _l.status == 'available';
  bool get _reserved => _l.status == 'reserved';
  bool get _done => _l.status == 'sold' || _l.status == 'donated';

  // Loads the full, up-to-date details (seller/buyer contact, current status).
  Future<void> _refresh() async {
    try {
      final fresh = await Api.getListing(_l.id);
      if (mounted) setState(() => _l = fresh);
    } catch (_) {}
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<bool> _confirm(String title, String body, String yes) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true), child: Text(yes)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _run(Future<void> Function() action, String doneMsg) async {
    setState(() => _busy = true);
    try {
      await action();
      _snack(doneMsg);
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Something went wrong. Please try again.');
    }
    await _refresh();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _reserve() async {
    final free = _l.isFree;
    final ok = await _confirm(
      free ? 'Claim this item?' : 'Buy this item?',
      free
          ? 'This reserves it for you so nobody else can take it. Then message the donor and pick it up in a public place.'
          : 'This reserves it for you so nobody else can buy it. Then message the seller, meet in a public place and pay in person.',
      'Reserve it',
    );
    if (!ok) return;
    await _run(() => Api.reserve(_l.id), 'Reserved! Send a message to arrange the meet-up.');
  }

  Future<void> _received() async {
    final ok = await _confirm(
      'Did you get the item?',
      'Only confirm after you have the item in your hands.',
      'Yes, I received it',
    );
    if (!ok) return;
    await _run(() => Api.markReceived(_l.id), 'Marked as received. Enjoy!');
  }

  Future<void> _cancel() async {
    final ok = await _confirm(
      _mine ? 'Release this reservation?' : 'Cancel your reservation?',
      'The item will be available to everyone again.',
      _mine ? 'Release' : 'Cancel reservation',
    );
    if (!ok) return;
    await _run(() => Api.cancelReservation(_l.id), 'Done. The item is available again.');
  }

  Future<void> _delete() async {
    final ok = await _confirm('Delete this listing?', 'This cannot be undone.', 'Delete');
    if (!ok) return;
    try {
      await Api.deleteListing(_l.id);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      _snack(e.message);
    }
  }

  Future<void> _message() async {
    setState(() => _busy = true);
    try {
      final id = await Api.startConversation(_l.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ChatScreen(conversationId: id)),
      );
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Could not open the chat.');
    }
    if (mounted) setState(() => _busy = false);
  }

  // ---------- small UI helpers ----------
  Widget _filled(IconData icon, String label, Future<void> Function() fn) => SizedBox(
        height: 52,
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _busy ? null : () => fn(),
          icon: Icon(icon),
          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      );

  Widget _outlined(IconData icon, String label, Future<void> Function() fn,
          {bool danger = false}) =>
      SizedBox(
        height: 52,
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _busy ? null : () => fn(),
          icon: Icon(icon),
          label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          style: OutlinedButton.styleFrom(
            foregroundColor: danger ? _red : null,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      );

  Widget _note(IconData icon, String title, String text, Color base) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tone(context, base),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22, color: base),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(text, style: const TextStyle(height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget? _banner() {
    final doneWord = _l.isFree ? 'donated' : 'sold';

    if (_mine) {
      if (_available) {
        return _note(Icons.info_outline, 'This is your listing',
            'Buyers can message you about this item.', kBrand);
      }
      if (_reserved) {
        final who = _l.buyerName.isEmpty ? 'a buyer' : _l.buyerName;
        final contact = _l.buyerContact.isEmpty
            ? 'They have not added a contact number.'
            : 'Contact number: ${_l.buyerContact}.';
        return _note(Icons.hourglass_top_rounded, 'Reserved by $who',
            '$contact Meet in a public place. The item is marked $doneWord once they confirm they received it.',
            _amber);
      }
      return _note(Icons.check_circle_outline, _l.isFree ? 'Donated' : 'Sold',
          'This item was handed over.', _green);
    }
    if (_iAmBuyer) {
      if (_reserved) {
        final phone =
            _l.sellerContact.isEmpty ? '' : ' Their number: ${_l.sellerContact}.';
        return _note(
            Icons.hourglass_top_rounded,
            'You reserved this item',
            (_l.isFree
                    ? 'Message the donor to arrange a pick-up, then tap "I received this item".'
                    : 'Message the seller to arrange a meet-up. Pay in person, then tap "I received this item".') +
                phone,
            _amber);
      }
      if (_done) {
        return _note(Icons.check_circle_outline, 'You received this item',
            'Thanks for using Preloved!', _green);
      }
    }
    if (!_available) {
      return _note(Icons.block_rounded, 'No longer available',
          'Someone else already reserved or took this item.', _grey);
    }
    return null;
  }

  Widget? _bottomBar() {
    final buttons = <Widget>[];
    if (_mine) {
      if (_available) {
        buttons.add(_outlined(Icons.delete_outline, 'Delete my listing', _delete, danger: true));
      } else if (_reserved) {
        buttons.add(_outlined(Icons.undo_rounded, 'Release reservation', _cancel));
      }
    } else if (_available) {
      buttons.add(_filled(
        _l.isFree ? Icons.volunteer_activism : Icons.shopping_bag_outlined,
        _l.isFree ? 'Claim this item' : 'Buy this item',
        _reserve,
      ));
      buttons.add(_outlined(
        Icons.chat_bubble_outline_rounded,
        _l.isFree ? 'Message donor' : 'Message seller',
        _message,
      ));
    } else if (_reserved && _iAmBuyer) {
      buttons.add(_filled(Icons.check_rounded, 'I received this item', _received));
      buttons.add(Row(
        children: [
          Expanded(
            child: _outlined(Icons.chat_bubble_outline_rounded, 'Message', _message),
          ),
          const SizedBox(width: 8),
          Expanded(child: _outlined(Icons.close_rounded, 'Cancel', _cancel, danger: true)),
        ],
      ));
    }
    if (buttons.isEmpty) return null;

    return Container(
      decoration: BoxDecoration(
        color: context.card,
        border: Border(top: BorderSide(color: context.line)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final b in buttons)
                    Padding(padding: const EdgeInsets.only(top: 8), child: b),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cat = catFor(_l.category);
    final banner = _banner();
    final solidBg = Color.alphaBlend(cat.bg(context), Theme.of(context).scaffoldBackgroundColor);
    final steps = _l.isFree
        ? '1. Tap Claim this item to reserve it.\n'
            '2. Message the donor and agree on a time and a public place.\n'
            '3. Pick it up in person, then tap I received this item.'
        : '1. Tap Buy this item to reserve it.\n'
            '2. Message the seller and agree on a time and a public place.\n'
            '3. Pay the seller in person, then tap I received this item.\n'
            'This version has no online payment or delivery.';

    return Scaffold(
      bottomNavigationBar: _bottomBar(),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 280,
            backgroundColor: solidBg,
            foregroundColor: context.ink,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: _Gallery(
                images: _l.images,
                icon: cat.icon,
                color: cat.color,
                bg: solidBg,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _l.isFree ? 'Free to claim' : formatPeso(_l.price),
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: context.brand),
                      ),
                      const SizedBox(height: 4),
                      Text(_l.title,
                          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          Chip(
                            avatar: Icon(cat.icon, size: 16, color: cat.color),
                            label: Text(_l.category),
                            backgroundColor: cat.bg(context),
                            side: BorderSide.none,
                          ),
                          if (_l.isFree)
                            Chip(
                              avatar: const Icon(Icons.volunteer_activism,
                                  size: 16, color: kAccent),
                              label: const Text('Donation'),
                              backgroundColor: tone(context, kAccent),
                              side: BorderSide.none,
                            ),
                        ],
                      ),
                      if (banner != null) ...[
                        const SizedBox(height: 16),
                        banner,
                      ],
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: cardDecoration(context),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                    child: _Info(Icons.verified_outlined, 'Condition',
                                        _l.conditionLabel.isEmpty ? '—' : _l.conditionLabel)),
                                Expanded(
                                    child: _Info(Icons.place_outlined, 'Location',
                                        _l.location.isEmpty ? 'Oroquieta City' : _l.location)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                    child: _Info(Icons.person_outline, 'Posted by',
                                        _l.sellerName.isEmpty ? 'You' : _l.sellerName)),
                                Expanded(
                                    child: _Info(Icons.straighten, 'Size',
                                        _l.size.isEmpty ? 'Not specified' : _l.size)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (_l.description.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(_l.description, style: const TextStyle(fontSize: 15, height: 1.5)),
                      ],
                      if (!_mine) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: tone(context, _amber),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.shield_outlined, size: 20, color: _amber),
                                  SizedBox(width: 8),
                                  Text('How it works',
                                      style: TextStyle(fontWeight: FontWeight.w800)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(steps, style: const TextStyle(height: 1.5)),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        decoration: cardDecoration(context),
                        child: ListTile(
                          leading: Icon(Icons.view_in_ar_outlined, color: context.brand),
                          title: const Text('See it in 3D and AR',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(_l.hasDimensions
                              ? 'See its real size before you meet.'
                              : 'Not available: no size was added.'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            if (!_l.hasDimensions) {
                              _snack('The seller did not add a size, so there is no 3D preview.');
                              return;
                            }
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => ArPreviewScreen(listing: _l)),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _Info(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: context.brand),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: context.muted)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Gallery extends StatefulWidget {
  final List<String> images;
  final IconData icon;
  final Color color;
  final Color bg;
  const _Gallery({
    required this.images,
    required this.icon,
    required this.color,
    required this.bg,
  });

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final _ctrl = PageController();
  int _i = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _arrow(IconData icon, VoidCallback onTap) => Material(
        color: Colors.black38,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final fallback = Center(child: Icon(widget.icon, size: 90, color: widget.color));
    if (widget.images.isEmpty) {
      return Container(color: widget.bg, child: fallback);
    }
    final n = widget.images.length;
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _ctrl,
          itemCount: n,
          onPageChanged: (i) => setState(() => _i = i),
          itemBuilder: (_, i) => Container(
            color: widget.bg,
            child: Image.network(
              widget.images[i],
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
            ),
          ),
        ),
        if (n > 1) ...[
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: _arrow(Icons.chevron_left_rounded, () => _ctrl.previousPage(
                  duration: const Duration(milliseconds: 250), curve: Curves.easeOut)),
            ),
          ),
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: _arrow(Icons.chevron_right_rounded, () => _ctrl.nextPage(
                  duration: const Duration(milliseconds: 250), curve: Curves.easeOut)),
            ),
          ),
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < n; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _i ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == _i ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
