import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/providers.dart';
import '../../domain/entities/contact.dart';
import '../../domain/usecases/validators.dart';

class ContactFormScreen extends ConsumerStatefulWidget {
  const ContactFormScreen({super.key, this.id});
  final String? id;

  @override
  ConsumerState<ContactFormScreen> createState() => _ContactFormScreenState();
}

class _ContactFormScreenState extends ConsumerState<ContactFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  Contact? _existing;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.id != null) _load(widget.id!);
  }

  Future<void> _load(String id) async {
    _busy = true;
    final contact =
        await ref.read(repositoryProvider).watchContact(id).first;
    if (!mounted) return;
    setState(() {
      _existing = contact;
      _name.text = contact?.name ?? '';
      _email.text = contact?.email ?? '';
      _phone.text = contact?.phone ?? '';
      _busy = false;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true); // blocks double taps
    await ref.read(saveContactProvider)(
      existing: _existing,
      name: _name.text,
      email: _email.text,
      phone: _phone.text,
    );
    if (mounted) context.pop();
  }

  Widget _field(TextEditingController controller, String label,
          String? Function(String?) validator, TextInputType type) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: type,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.id == null ? 'New contact' : 'Edit contact'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _field(_name, 'Name', validateName, TextInputType.name),
              _field(_email, 'Email', validateEmail,
                  TextInputType.emailAddress),
              _field(_phone, 'Phone', validatePhone, TextInputType.phone),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      );
}