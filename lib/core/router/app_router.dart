import 'package:go_router/go_router.dart';

import '../../features/contacts/presentation/screens/contact_detail_screen.dart';
import '../../features/contacts/presentation/screens/contact_form_screen.dart';
import '../../features/contacts/presentation/screens/contact_list_screen.dart';

final appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, __) => const ContactListScreen(),
      routes: [
        GoRoute(
          path: 'contact/new',
          builder: (_, __) => const ContactFormScreen(),
        ),
        GoRoute(
          path: 'contact/:id',
          builder: (_, s) => ContactDetailScreen(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: 'contact/:id/edit',
          builder: (_, s) => ContactFormScreen(id: s.pathParameters['id']),
        ),
      ],
    ),
  ],
);