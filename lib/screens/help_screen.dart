import 'package:flutter/material.dart';

import '../theme.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Help', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              _Section(
                icon: Icons.shopping_bag_outlined,
                title: 'Buying an item',
                lines: [
                  'Open an item for sale and tap Buy this item to reserve it.',
                  'Message the seller and agree on a time and a public place.',
                  'Pay the seller in person, then tap I received this item.',
                ],
              ),
              _Section(
                icon: Icons.volunteer_activism,
                title: 'Claiming a free item',
                lines: [
                  'Open a free item and tap Claim this item.',
                  'Message the donor and arrange a pick-up.',
                  'After you pick it up, tap I received this item.',
                ],
              ),
              _Section(
                icon: Icons.add_circle_outline,
                title: 'Selling or donating',
                lines: [
                  'Tap Sell or donate on the home screen.',
                  'Choose For sale or Free donation and fill in the details.',
                  'Find your items under Activity, then My listings.',
                ],
              ),
              _Section(
                icon: Icons.shield_outlined,
                title: 'Stay safe',
                lines: [
                  'Meet in a public place and bring a friend if you can.',
                  'Check the item before you pay.',
                  'This version has no online payment or delivery. Never send money in advance.',
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> lines;
  const _Section({required this.icon, required this.title, required this.lines});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: context.tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: context.brand, size: 20),
              ),
              const SizedBox(width: 12),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < lines.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i + 1}.  ', style: TextStyle(color: context.muted)),
                  Expanded(child: Text(lines[i], style: const TextStyle(height: 1.4))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
