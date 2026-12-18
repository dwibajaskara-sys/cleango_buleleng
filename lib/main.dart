import 'package:flutter/material.dart';

import 'package:flutter/widgets.dart';

import 'app.dart';
import 'core/config/env.dart';
import 'core/config/supabase_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = await prepareCleanGoApp(
    supabaseUrl: Env.supabaseUrl,
    supabaseAnonKey: Env.supabaseAnonKey,
    initializeSupabase: AppSupabase.initialize,
  );
  runApp(app);
}

Future<CleanGoApp> prepareCleanGoApp({
  required String supabaseUrl,
  required String supabaseAnonKey,
  required Future<void> Function() initializeSupabase,
}) async {
  var showSupabaseConfigWarning =
      supabaseUrl.trim().isEmpty || supabaseAnonKey.trim().isEmpty;

  if (!showSupabaseConfigWarning) {
    try {
      await initializeSupabase();
    } catch (_) {
      showSupabaseConfigWarning = true;
    }
  }

  return CleanGoApp(showSupabaseConfigWarning: showSupabaseConfigWarning);
}
