import 'package:flutter/material.dart';

import '../api.dart';
import '../auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Shown once after a new account is verified, to save name, barangay and contact.
class CompleteProfileScreen extends StatefulWidget {
  final Future<void> Function() onDone;
  const CompleteProfileScreen({super.key, required this.onDone});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(text: AuthService.user?.displayName ?? '');
  final _barangay = TextEditingController();
  final _contact = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _barangay.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await Api.createProfile(
        name: _name.text.trim(),
        barangay: _barangay.text.trim(),
        contact: _contact.text.trim(),
      );
      await widget.onDone();
      return;
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong. Please try again.');
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFE5484D);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppLogo(size: 44),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(26),
                  decoration: cardDecoration(context, radius: 26),
                  child: Form(
                    key: _form,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Almost there!',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text('Tell neighbours who you are. You can leave the number blank.',
                            style: TextStyle(color: context.muted, height: 1.4)),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _name,
                          decoration:
                              inputDeco(context, 'Full name', icon: Icons.person_outline),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _barangay,
                          decoration: inputDeco(context, 'Barangay (e.g. Poblacion I)',
                              icon: Icons.place_outlined),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _contact,
                          keyboardType: TextInputType.phone,
                          decoration: inputDeco(context, 'Contact number (optional)',
                              icon: Icons.phone_outlined),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tone(context, red),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(_error!, style: const TextStyle(color: red)),
                          ),
                        ],
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            style: FilledButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.5))
                                : const Text('Continue',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                          ),
                        ),
                        TextButton(
                          onPressed: AuthService.signOut,
                          child: const Text('Use a different account'),
                        ),
                      ],
                    ),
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
