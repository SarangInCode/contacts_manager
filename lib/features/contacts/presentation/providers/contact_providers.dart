import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/providers.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/contact.dart';

final contactsProvider = StreamProvider.autoDispose
    .family<List<Contact>, String>((ref, query) =>
        ref.watch(repositoryProvider).watchContacts(query: query));

final failedCountProvider = StreamProvider(
    (ref) => ref.watch(syncEngineProvider).watchFailedCount());

class PagingState {
  const PagingState({
    this.skip = 0,
    this.hasMore = true,
    this.isLoading = false,
    this.error,
  });
  final int skip;
  final bool hasMore;
  final bool isLoading;
  final String? error;
}

class PagingNotifier extends Notifier<PagingState> {
  @override
  PagingState build() {
    Future.microtask(refresh);
    return const PagingState();
  }

  Future<void> refresh() => _load(0);

  Future<void> loadMore() async {
    if (state.hasMore && state.error == null) await _load(state.skip);
  }

  Future<void> retry() => _load(state.skip);

  Future<void> _load(int skip) async {
    if (state.isLoading) return;
    state = PagingState(skip: state.skip, isLoading: true);
    try {
      final hasMore = await ref.read(repositoryProvider).fetchPage(skip);
      state = PagingState(skip: skip + 20, hasMore: hasMore);
    } on Failure catch (e) {
      state = PagingState(skip: skip, error: e.message);
    }
  }
}

final pagingProvider =
    NotifierProvider<PagingNotifier, PagingState>(PagingNotifier.new);

final contactProvider = StreamProvider.autoDispose.family<Contact?, String>(
    (ref, id) => ref.watch(repositoryProvider).watchContact(id));