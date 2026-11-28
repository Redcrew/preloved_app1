import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'listing_detail_screen.dart';

class MyActivityScreen extends StatefulWidget {
  final ValueListenable<int> tabIndex;
  final int myIndex;
  const MyActivityScreen({super.key, required this.tabIndex, required this.myIndex});

  @override
  State<MyActivityScreen> createState() => _MyActivityScreenState();
}

class _MyActivityScreenState extends State<MyActivityScreen> {
  Activity? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.tabIndex.addListener(_onTab);
    _load();
  }

  void _onTab() {
    if (widget.tabIndex.value == widget.myIndex) _load();
  }

  @override
  void dispose() {
    widget.tabIndex.removeListener(_onTab);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _data == null;
      _error = null;
    });
    try {
      final d = await Api.getActivity();
      if (!mounted) return;
      setState(() {
        _data = d;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not load your activity.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _open(Listing l) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l)),
    );
    if (mounted) _load();
  }

  Widget _tab(List<Listing> items, IconData icon, String title, String empty) {
    return RefreshIndicator(
      onRefresh: _load,
      child: items.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 60),
                EmptyState(icon: icon, title: title, message: empty),
              ],
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => FadeSlideIn(
                    index: i,
                    child: _ActivityTile(
                      listing: items[i],
                      onTap: () => _open(items[i]),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('My activity',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
          backgroundColor: Colors.transparent,
          scrolledUnderElevation: 0,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Purchases'),
              Tab(text: 'Claimed'),
              Tab(text: 'My listings'),
            ],
          ),
        ),
        body: _loading
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [
                  TileSkeleton(),
                  SizedBox(height: 12),
                  TileSkeleton(),
                  SizedBox(height: 12),
                  TileSkeleton(),
                ],
              )
            : (_error != null && d == null)
                ? ErrorState(message: _error!, onRetry: _load)
                : TabBarView(
                    children: [
                      _tab(d!.purchases, Icons.shopping_bag_outlined, 'No purchases yet',
                          'Open an item for sale and tap Buy this item.'),
                      _tab(d.claimed, Icons.volunteer_activism, 'Nothing claimed yet',
                          'Open a free item and tap Claim this item.'),
                      _tab(d.mine, Icons.inventory_2_outlined, 'No listings yet',
                          'Tap Sell or donate on the home screen to post your first item.'),
                    ],
                  ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final Listing listing;
  final VoidCallback onTap;
  const _ActivityTile({required this.listing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cat = catFor(listing.category);
    Color base;
    switch (listing.status) {
      case 'reserved':
        base = const Color(0xFFF5A524);
        break;
      case 'sold':
      case 'donated':
        base = const Color(0xFF6F8A99);
        break;
      default:
        base = const Color(0xFF2FA46A);
    }

    return Container(
      decoration: cardDecoration(context, radius: 18),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: cat.bg(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: listing.images.isNotEmpty
                      ? Image.network(
                          listing.images.first,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              Icon(cat.icon, color: cat.color, size: 30),
                        )
                      : Icon(cat.icon, color: cat.color, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(listing.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(
                        listing.isFree ? 'Free' : formatPeso(listing.price),
                        style: TextStyle(fontWeight: FontWeight.w800, color: context.brand),
                      ),
                      if (listing.location.isNotEmpty)
                        Text(listing.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5, color: context.muted)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: tone(context, base),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(listing.statusLabel,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: context.isDark ? Colors.white : base)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
