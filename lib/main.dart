import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:groomu/providers/user_provider.dart';
import 'package:groomu/screens/auth.dart';
import 'package:groomu/widgets/profile_check_guard_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override 
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GroomU',
      theme: FlexThemeData.light(scheme: FlexScheme.aquaBlue),
      themeMode: ThemeMode.system,
      home: const _AuthGate(),
    );
  }
}
class _AuthGate extends ConsumerWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, stack) => Scaffold(
        body: Center(child: Text('Auth error: $err')),
      ),
      data: (state) {
        final session = state.session;
        if (session == null) {
          return const AuthScreen();
        }
        return ProfileCheckGuard(
          key: ValueKey(session.user.id),
          userId: session.user.id,
        );
      },
    );
  }
}
