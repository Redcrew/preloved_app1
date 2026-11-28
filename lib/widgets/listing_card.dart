import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'common.dart';

class ListingCard extends StatelessWidget {
  final Listing listing;
  final VoidCallback onTap;
  final int index;

  const ListingCard({
    super.key,
    required this.listing,
    required this.onTap,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final cat = catFor(listing.category);
    final fallback = Center(child: Icon(cat.icon, size: 50, color: cat.color));

    return FadeSlideIn(
      index: index,
      child: Container(
        decoration: cardDecoration(context, radius: 22),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(
                        color: cat.bg(context),
                        child: listing.images.isNotEmpty
                            ? Image.network(
                                listing.images.first,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => fallback,
                              )
                            : fallback,
                      ),
                      if (listing.isFree)
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: kAccent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.volunteer_activism, size: 13, color: Colors.white),
                                SizedBox(width: 4),
                                Text('Free',
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        listing.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.place_outlined, size: 14, color: context.muted),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              listing.location.isEmpty ? 'Oroquieta City' : listing.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, color: context.muted),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        listing.priceLabel,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: listing.isFree ? context.brand : context.ink,
                        ),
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
