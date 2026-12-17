import 'package:go_router/go_router.dart';

import '../../features/contacts/presentation/screens/contact_list_screen.dart';

final appRouter = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (_, __) => const ContactListScreen()),
  ],
);  