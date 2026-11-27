import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:clean_riverpod/core/routing/app_router.dart';

/// Builds the app shell and listens to the router provider.
class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watching the provider lets the shell rebuild if the router is replaced.
    // The router and MaterialApp form the presentation shell, while feature
    // widgets remain responsible only for their own UI and state.
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Riverpod Clean Architecture Template',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3659D9)),
        useMaterial3: true,
      ),
      routerConfig: router,
    );
  }
}
