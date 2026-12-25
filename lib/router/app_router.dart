import 'package:go_router/go_router.dart';
import '../screens/home/home_screen.dart';
import '../screens/connection/add_connection_screen.dart';
import '../screens/connection/connection_detail_screen.dart';
import '../screens/query/supabase_query_screen.dart';
import '../screens/query/pinecone_query_screen.dart';
import '../screens/chat/chat_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/shell/shell_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/connections/add',
      builder: (context, state) => const AddConnectionScreen(),
    ),
    GoRoute(
      path: '/connections/:id',
      builder: (context, state) => ConnectionDetailScreen(
        connectionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/connections/:id/edit',
      builder: (context, state) => AddConnectionScreen(
        editConnectionId: state.pathParameters['id'],
      ),
    ),
    GoRoute(
      path: '/connections/:id/query/supabase',
      builder: (context, state) => SupabaseQueryScreen(
        connectionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/connections/:id/query/pinecone',
      builder: (context, state) => PineconeQueryScreen(
        connectionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/connections/:id/chat',
      builder: (context, state) => ChatScreen(
        connectionId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/connections/:id/shell',
      builder: (context, state) => ShellScreen(
        connectionId: state.pathParameters['id']!,
      ),
    ),
  ],
);
