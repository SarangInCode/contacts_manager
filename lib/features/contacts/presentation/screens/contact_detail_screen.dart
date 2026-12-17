import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/providers.dart';
import '../providers/contact_providers.dart';

class ContactDetailScreen extends ConsumerWidget {
  const ContactDetailScreen({super.key, required this.id});
  final String id;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete contact?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final delete = ref.read(deleteContactProvider);
    context.go('/');
    await delete(id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contact = ref.watch(contactProvider(id)).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Details'),
        actions: [
          if (contact != null) ...[
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => context.push('/contact/$id/edit'),
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () => _delete(context, ref),
            ),
          ],
        ],
      ),
      body: contact == null
          ? const Center(child: Text('Contact not available'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(contact.name,
                    style: Theme.of(context).textTheme.headlineSmall),
                ListTile(
                  leading: const Icon(Icons.email),
                  title: Text(
                      contact.email.isEmpty ? 'No email' : contact.email),
                ),
                ListTile(
                  leading: const Icon(Icons.phone),
                  title: Text(
                      contact.phone.isEmpty ? 'No phone' : contact.phone),
                ),
                ListTile(
                  leading: const Icon(Icons.sync),
                  title: Text('Sync: ${contact.syncStatus.name}'),
                ),
              ],
            ),
    );
  }
}