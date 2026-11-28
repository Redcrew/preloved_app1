import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/listing_card.dart';
import 'listing_detail_screen.dart';
import 'post_listing_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _grid = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 230,
    mainAxisSpacing: 16,
    crossAxisSpacing: 16,
    childAspectRatio: 0.74,
  );

  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  List<Listing> _items = [];
  bool _loading = true;
  String? _error;
  String _type = 'all'; // all | sale | free
  String? _category;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await Api.getListings(
        search: _searchCtrl.text.trim(),
        category: _category,
        free: _type == 'free' ? true : (_type == 'sale' ? false : null),
      );
      if (!mounted) return;
      setState(() {
        _items = data;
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
          _error = 'Could not load items.';
          _loading = false;
        });
      }
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
    setState(() {});
  }

  Future<void> _openDetail(Listing l) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ListingDetailScreen(listing: l)),
    );
    if (mounted) _load();
  }

  Future<void> _openPost() async {
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const PostListingScreen()),
    );
    if (posted == true) _load();
  }

  Widget _searchField() {
    return TextField(
      controller: _searchCtrl,
      onChanged: _onSearchChanged,
      decoration: InputDecoration(
        hintText: 'Search items or places',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _searchCtrl.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _searchCtrl.clear();
                  _load();
                  setState(() {});
                },
              ),
        filled: true,
        fillColor: context.card,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: context.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: context.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: context.brand, width: 1.6),
        ),
      ),
    );
  }

  Widget _banner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: kHeroGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Give things a second life',
                    style: TextStyle(
                        color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Sell what you do not use, donate it, or find a bargain nearby.',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.88),
                        height: 1.35,
                        fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Icon(Icons.eco_rounded, size: 56, color: Colors.white.withValues(alpha: 0.35)),
        ],
      ),
    );
  }

  Widget _typeChips(double side) {
    const types = [
      ['all', 'All'],
      ['sale', 'For sale'],
      ['free', 'Free'],
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 20, side, 4),
      child: Wrap(
        spacing: 8,
        children: [
          for (final t in types)
            ChoiceChip(
              label: Text(t[1]),
              selected: _type == t[0],
              showCheckmark: false,
              onSelected: (_) {
                setState(() => _type = t[0]);
                _load();
              },
            ),
        ],
      ),
    );
  }

  Widget _categoryChips(double side) {
    Widget chip(String label, IconData icon, Color color, bool selected, VoidCallback onTap) {
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          avatar: Icon(icon, size: 18, color: selected ? Colors.white : color),
          label: Text(label),
          selected: selected,
          showCheckmark: false,
          selectedColor: context.isDark ? kBrandDark : kBrand,
          labelStyle: TextStyle(
            color: selected ? Colors.white : context.ink,
            fontWeight: FontWeight.w600,
          ),
          onSelected: (_) => onTap(),
        ),
      );
    }

    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: side, vertical: 6),
        children: [
          chip('All categories', Icons.apps_rounded, context.brand, _category == null, () {
            setState(() => _category = null);
            _load();
          }),
          for (final c in categories)
            chip(c.name, c.icon, c.color, _category == c.name, () {
              setState(() => _category = c.name);
              _load();
            }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fullName = (Api.currentUser?['name'] ?? 'there').toString();
    final first = fullName.split(' ').first;
    final initial = fullName.isEmpty ? '?' : fullName[0].toUpperCase();
    final width = MediaQuery.of(context).size.width;
    final side = (width > 1100 ? (width - 1100) / 2 : 0.0) + 18;

    final bool searching = _searchCtrl.text.trim().isNotEmpty || _category != null || _type != 'all';

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openPost,
        backgroundColor: kAccent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Sell or donate', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(side, 14, side, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const AppLogo(size: 34),
                          const Spacer(),
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: context.tint,
                            child: Text(initial,
                                style: TextStyle(
                                    color: context.brand, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text('Hi, $first 👋',
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
                      const SizedBox(height: 2),
                      Text('What are you looking for today?',
                          style: TextStyle(color: context.muted)),
                      const SizedBox(height: 16),
                      _searchField(),
                      const SizedBox(height: 16),
                      _banner(),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(child: _typeChips(side)),
            SliverToBoxAdapter(child: _categoryChips(side)),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(side, 14, side, 12),
                child: Text(
                  _loading
                      ? 'Looking around…'
                      : '${_items.length} item${_items.length == 1 ? '' : 's'} near you',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            if (_loading)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 0, side, 100),
                sliver: SliverGrid(
                  gridDelegate: _grid,
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => const ListingCardSkeleton(),
                    childCount: 6,
                  ),
                ),
              )
            else if (_error != null)
              SliverToBoxAdapter(child: ErrorState(message: _error!, onRetry: _load))
            else if (_items.isEmpty)
              SliverToBoxAdapter(
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: searching ? 'No matches' : 'Nothing here yet',
                  message: searching
                      ? 'Try another search or clear the filters.'
                      : 'Be the first to post an item in your area.',
                  actionLabel: 'Sell or donate',
                  onAction: _openPost,
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, 0, side, 100),
                sliver: SliverGrid(
                  gridDelegate: _grid,
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => ListingCard(
                      index: i,
                      listing: _items[i],
                      onTap: () => _openDetail(_items[i]),
                    ),
                    childCount: _items.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
