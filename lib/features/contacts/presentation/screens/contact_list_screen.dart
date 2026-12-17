import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/contact.dart';
import '../providers/contact_providers.dart';

class ContactListScreen extends ConsumerStatefulWidget {
  const ContactListScreen({super.key});

  @override
  ConsumerState<ContactListScreen> createState() => _ContactListScreenState();
}

class _ContactListScreenState extends ConsumerState<ContactListScreen> {
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      setState(() => _query = text.trim());
      if (_query.isEmpty) return;
      try {
        await ref.read(repositoryProvider).searchRemote(_query);
      } on Failure {
        // Offline: local results are already on screen.
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final contacts = ref.watch(contactsProvider(_query));
    final paging = ref.watch(pagingProvider);
    final failed = ref.watch(failedCountProvider).valueOrNull ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Contacts')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/contact/new'),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: _onSearch,
              decoration: const InputDecoration(
                hintText: 'Search name or email',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          if (failed > 0)
            ListTile(
              title: Text('$failed change(s) failed to sync'),
              trailing: TextButton(
                onPressed: () => ref.read(syncEngineProvider).retryFailed(),
                child: const Text('Retry'),
              ),
            ),
          Expanded(
            child: contacts.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) =>
                  const Center(child: Text('Could not read contacts')),
              data: (list) => _buildList(list, paging),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<Contact> list, PagingState paging) {
    if (list.isEmpty && paging.isLoading && _query.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final notifier = ref.read(pagingProvider.notifier);

    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (_query.isEmpty && n.metrics.extentAfter < 300) {
            notifier.loadMore();
          }
          return false;
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: list.length + 1,
          itemBuilder: (context, i) => i < list.length
              ? _ContactTile(list[i])
              : _footer(list.isEmpty, paging),
        ),
      ),
    );
  }

  Widget _footer(bool isEmpty, PagingState paging) {
    final Widget child;
    if (paging.error != null && _query.isEmpty) {
      child = Column(
        children: [
          Text(paging.error!),
          TextButton(
            onPressed: ref.read(pagingProvider.notifier).retry,
            child: const Text('Retry'),
          ),
        ],
      );
    } else if (paging.isLoading && _query.isEmpty) {
      child = const CircularProgressIndicator();
    } else if (isEmpty) {
      child = const Text('No contacts found');
    } else {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(child: child),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile(this.contact);
  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final hasAvatar = contact.avatar.isNotEmpty;
    return ListTile(
      onTap: () => context.push('/contact/${contact.localId}'),
      leading: CircleAvatar(
        foregroundImage: hasAvatar ? NetworkImage(contact.avatar) : null,
        onForegroundImageError: hasAvatar ? (_, __) {} : null,
        child: const Icon(Icons.person),
      ),
      title: Text(
        contact.name.isEmpty ? 'No name' : contact.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${contact.email.isEmpty ? 'No email' : contact.email}\n'
        '${contact.phone.isEmpty ? 'No phone' : contact.phone}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: switch (contact.syncStatus) {
        SyncStatus.synced => const Icon(Icons.cloud_done_outlined),
        SyncStatus.pending => const Icon(Icons.cloud_upload_outlined),
        SyncStatus.failed => const Icon(Icons.error_outline, color: Colors.red),
      },
    );
  }
}