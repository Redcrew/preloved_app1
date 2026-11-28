import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../config.dart';
import '../models.dart';
import '../theme.dart';

/// Shows the item as a true-to-size 3D box you can rotate. On a phone with AR
/// support (and an online https backend) the AR button places it in your room.
class ArPreviewScreen extends StatefulWidget {
  final Listing listing;
  const ArPreviewScreen({super.key, required this.listing});

  @override
  State<ArPreviewScreen> createState() => _ArPreviewScreenState();
}

class _ArPreviewScreenState extends State<ArPreviewScreen> {
  bool _withPerson = false;

  String _hex(Color c) {
    String two(double v) =>
        (v * 255).round().clamp(0, 255).toInt().toRadixString(16).padLeft(2, '0');
    return '${two(c.r)}${two(c.g)}${two(c.b)}';
  }

  String get _url {
    final l = widget.listing;
    final cat = catFor(l.category);
    String n(double v) => v.toStringAsFixed(1);
    final person = _withPerson ? '-p' : '';
    // A clean address that ends in .glb: Google's AR screen is picky about extra parts.
    return '$apiBaseUrl/ar/m/${n(l.lengthCm!)}x${n(l.widthCm!)}x${n(l.heightCm!)}-${_hex(cat.color)}$person.glb';
  }

  String _cm(double v) => v == v.roundToDouble() ? '${v.round()} cm' : '${v.toStringAsFixed(1)} cm';

  Widget _dim(String label, double value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: context.tint,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: context.muted)),
            const SizedBox(height: 2),
            Text(_cm(value),
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w800, color: context.brand)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.listing;
    final url = _url;
    final viewerBg = context.isDark ? const Color(0xFF16211E) : const Color(0xFFE9F0EE);

    return Scaffold(
      appBar: AppBar(
        title: const Text('3D and AR preview', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              SizedBox(
                height: 340,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: ModelViewer(
                    key: ValueKey(url),
                    src: url,
                    alt: '3D model showing the size of ${l.title}',
                    ar: !_withPerson,
                    arModes: const ['scene-viewer', 'webxr', 'quick-look'],
                    arScale: ArScale.fixed,
                    arPlacement: ArPlacement.floor,
                    autoRotate: true,
                    cameraControls: true,
                    shadowIntensity: 1,
                    backgroundColor: viewerBg,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(l.title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _dim('Length', l.lengthCm!),
                  const SizedBox(width: 10),
                  _dim('Width', l.widthCm!),
                  const SizedBox(width: 10),
                  _dim('Height', l.heightCm!),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: cardDecoration(context),
                child: SwitchListTile(
                  value: _withPerson,
                  onChanged: (v) => setState(() => _withPerson = v),
                  title: const Text('Compare with a person (1.7 m)',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(_withPerson
                      ? 'AR is off while comparing. Turn this off to use AR.'
                      : 'Shows a grey person-sized block beside the item.'),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: tone(context, const Color(0xFFF5A524)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.view_in_ar_outlined, size: 20, color: Color(0xFFF5A524)),
                        SizedBox(width: 8),
                        Text('Using AR on your phone',
                            style: TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      '1. Open Preloved on an Android phone that supports AR.\n'
                      '2. Tap the AR button in the corner of the 3D view.\n'
                      '3. Point the camera at the floor and move slowly.\n'
                      '4. The box appears at the real size of the item.\n\n'
                      'The box shows the size only, not the exact shape. AR needs the app '
                      'to be online (https); on a computer you get the 3D view only.',
                      style: TextStyle(height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
