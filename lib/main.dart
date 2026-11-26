import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:clean_riverpod/app.dart';

// Flutter calls main() first when the app starts.
void main() {
  // Mount the app's root widget. ProviderScope creates the Riverpod container
  // that descendant widgets use to access providers.
  runApp(const ProviderScope(child: App()));
}
