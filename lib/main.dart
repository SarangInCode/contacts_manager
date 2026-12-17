import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/di/providers.dart';
import 'core/router/app_router.dart';

void main() => runApp(const ProviderScope(child: ContactsApp()));

class ContactsApp extends ConsumerWidget {
  const ContactsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncEngineProvider); // starts syncing
    return MaterialApp.router(
      title: 'Contacts',
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
    );
  }
}