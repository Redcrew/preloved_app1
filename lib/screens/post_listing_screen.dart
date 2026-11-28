import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../api.dart';
import '../theme.dart';

class _Picked {
  final Uint8List bytes;
  final String name;
  _Picked(this.bytes, this.name);
}

class PostListingScreen extends StatefulWidget {
  const PostListingScreen({super.key});

  @override
  State<PostListingScreen> createState() => _PostListingScreenState();
}

class _PostListingScreenState extends State<PostListingScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _len = TextEditingController();
  final _wid = TextEditingController();
  final _hei = TextEditingController();
  final _location = TextEditingController();

  final _picker = ImagePicker();
  final List<_Picked> _photos = [];

  String _category = categories.first.name;
  String _condition = 'good';
  bool _isFree = false;
  bool _saving = false;
  String? _error;

  static const _conditions = ['like new', 'good', 'fair', 'worn'];

  @override
  void initState() {
    super.initState();
    _location.text = (Api.currentUser?['barangay'] ?? '').toString();
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    _len.dispose();
    _wid.dispose();
    _hei.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;

    // Size is optional, but if you fill one box you need all three (in cm).
    Map<String, dynamic>? dims;
    final l = double.tryParse(_len.text.trim().replaceAll(',', '.'));
    final w = double.tryParse(_wid.text.trim().replaceAll(',', '.'));
    final h = double.tryParse(_hei.text.trim().replaceAll(',', '.'));
    final anyFilled = _len.text.trim().isNotEmpty ||
        _wid.text.trim().isNotEmpty ||
        _hei.text.trim().isNotEmpty;
    if (anyFilled) {
      bool ok(double? v) => v != null && v >= 1 && v <= 1000;
      if (!ok(l) || !ok(w) || !ok(h)) {
        setState(() => _error =
            'Enter length, width and height as numbers from 1 to 1000 cm, or leave all three empty.');
        return;
      }
      dims = {'length': l, 'width': w, 'height': h};
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final urls = <String>[];
      for (final p in _photos) {
        urls.add(await Api.uploadImage(p.bytes, p.name));
      }
      await Api.createListing({
        'title': _title.text.trim(),
        'description': _desc.text.trim(),
        'category': _category,
        'condition': _condition,
        'isFree': _isFree,
        if (!_isFree) 'price': double.parse(_price.text.trim()),
        'location': _location.text.trim(),
        if (dims != null) 'dimensions': dims,
        'images': urls,
      });
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= 4) return;
    try {
      final x = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        setState(() => _error = 'That photo is bigger than 5 MB. Choose a smaller one.');
        return;
      }
      setState(() {
        _photos.add(_Picked(bytes, x.name));
        _error = null;
      });
    } catch (_) {
      setState(() => _error = 'Could not open the photo picker.');
    }
  }

  Widget _photoStrip() {
    return SizedBox(
      height: 96,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < _photos.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(_photos[i].bytes,
                        width: 96, height: 96, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: InkWell(
                      onTap: () => setState(() => _photos.removeAt(i)),
                      child: const CircleAvatar(
                        radius: 12,
                        backgroundColor: Colors.black54,
                        child: Icon(Icons.close, size: 14, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (_photos.length < 4)
            InkWell(
              onTap: _pickPhoto,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: context.field,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.line),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined, color: context.brand),
                    const SizedBox(height: 4),
                    Text('Add photo', style: TextStyle(fontSize: 12, color: context.muted)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Post an item', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              children: [
                _label('What are you posting?'),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                        value: false, icon: Icon(Icons.sell_outlined), label: Text('For sale')),
                    ButtonSegment(
                        value: true,
                        icon: Icon(Icons.volunteer_activism),
                        label: Text('Free donation')),
                  ],
                  selected: {_isFree},
                  onSelectionChanged: (s) => setState(() => _isFree = s.first),
                ),
                _label('Photos (up to 4, optional)'),
                _photoStrip(),
                _label('Item details'),
                TextFormField(
                  controller: _title,
                  decoration: inputDeco(context, 'Title',
                      icon: Icons.title_rounded, hint: 'e.g. Wooden study table'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
                ),
                const SizedBox(height: 12),
                if (!_isFree) ...[
                  TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: inputDeco(context, 'Price (₱)', icon: Icons.payments_outlined),
                    validator: (v) {
                      final n = double.tryParse((v ?? '').trim());
                      if (n == null || n <= 0) return 'Enter a price above 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _desc,
                  maxLines: 3,
                  decoration:
                      inputDeco(context, 'Description', hint: 'Condition, scratches, how old, etc.'),
                ),
                _label('Category'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in categories)
                      ChoiceChip(
                        avatar: Icon(c.icon, size: 18, color: c.color),
                        label: Text(c.name),
                        selected: _category == c.name,
                        onSelected: (_) => setState(() => _category = c.name),
                      ),
                  ],
                ),
                _label('Condition'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final c in _conditions)
                      ChoiceChip(
                        label: Text(c[0].toUpperCase() + c.substring(1)),
                        selected: _condition == c,
                        onSelected: (_) => setState(() => _condition = c),
                      ),
                  ],
                ),
                _label('Where and how big'),
                TextFormField(
                  controller: _location,
                  decoration:
                      inputDeco(context, 'Location (barangay)', icon: Icons.place_outlined),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final f in [
                      ['Length', _len],
                      ['Width', _wid],
                      ['Height', _hei],
                    ])
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: f[0] == 'Height' ? 0 : 10),
                          child: TextFormField(
                            controller: f[1] as TextEditingController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: inputDeco(context, f[0] as String, hint: 'cm'),
                          ),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Size in cm (optional). It adds a true-to-size 3D and AR preview to your item.',
                    style: TextStyle(fontSize: 12.5, color: context.muted),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tone(context, const Color(0xFFE5484D)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(_error!, style: const TextStyle(color: Color(0xFFE5484D))),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    onPressed: _saving ? null : _submit,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5))
                        : Text(_isFree ? 'Post donation' : 'Post for sale',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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
