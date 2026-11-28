import 'package:flutter/material.dart';

import '../api.dart';
import '../auth_service.dart';
import '../theme.dart';
import '../theme_controller.dart';
import '../widgets/notifications_card.dart';
import 'help_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback onOpenActivity;
  const ProfileScreen({super.key, required this.onOpenActivity});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic> get _u => Api.currentUser ?? {};

  String _text(String key, String fallback) {
    final v = (_u[key] ?? '').toString().trim();
    return v.isEmpty ? fallback : v;
  }

  Future<void> _edit() async {
    final name = TextEditingController(text: (_u['name'] ?? '').toString());
    final barangay = TextEditingController(text: (_u['barangay'] ?? '').toString());
    final contact = TextEditingController(text: (_u['contact'] ?? '').toString());

    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: inputDeco(dialogContext, 'Full name', icon: Icons.person_outline),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: barangay,
                decoration: inputDeco(dialogContext, 'Barangay', icon: Icons.place_outlined),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: contact,
                keyboardType: TextInputType.phone,
                decoration: inputDeco(dialogContext, 'Contact number', icon: Icons.phone_outlined),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save')),
        ],
      ),
    );

    final newName = name.text.trim();
    final newBarangay = barangay.text.trim();
    final newContact = contact.text.trim();
    name.dispose();
    barangay.dispose();
    contact.dispose();
    if (save != true) return;

    if (newName.isEmpty) {
      _snack('Your name cannot be empty.');
      return;
    }
    try {
      await Api.createProfile(name: newName, barangay: newBarangay, contact: newContact);
      if (mounted) setState(() {});
      _snack('Profile updated.');
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (_) {
      _snack('Could not save your profile.');
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.brand),
          const SizedBox(width: 12),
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
      ),
    );
  }

  Widget _link(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: context.brand),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _text('name', 'Preloved user');
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              // ---------- Header ----------
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: kHeroGradient,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      child: Text(initial,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(_text('email', ''),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---------- Details ----------
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 12, 10),
                decoration: cardDecoration(context),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Your details',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        ),
                        TextButton.icon(
                          onPressed: _edit,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Edit'),
                        ),
                      ],
                    ),
                    _row(Icons.place_outlined, 'Barangay', _text('barangay', 'Not set')),
                    _row(Icons.phone_outlined, 'Contact number', _text('contact', 'Not set')),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              const NotificationsCard(),
              const SizedBox(height: 16),

              // ---------- Appearance ----------
              Container(
                padding: const EdgeInsets.all(18),
                decoration: cardDecoration(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Appearance',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    ValueListenableBuilder<ThemeMode>(
                      valueListenable: ThemeController.mode,
                      builder: (context, mode, _) => SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                                value: ThemeMode.system,
                                icon: Icon(Icons.brightness_auto_outlined),
                                label: Text('Device')),
                            ButtonSegment(
                                value: ThemeMode.light,
                                icon: Icon(Icons.light_mode_outlined),
                                label: Text('Light')),
                            ButtonSegment(
                                value: ThemeMode.dark,
                                icon: Icon(Icons.dark_mode_outlined),
                                label: Text('Dark')),
                          ],
                          selected: {mode},
                          onSelectionChanged: (s) => ThemeController.set(s.first),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---------- Links ----------
              Container(
                decoration: cardDecoration(context),
                child: Column(
                  children: [
                    _link(Icons.receipt_long_outlined, 'My activity', widget.onOpenActivity),
                    Divider(height: 1, color: context.line),
                    _link(Icons.help_outline_rounded, 'Help and safety tips', () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const HelpScreen()),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              OutlinedButton.icon(
                onPressed: AuthService.signOut,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Sign out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE5484D),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
