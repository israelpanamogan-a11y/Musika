import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Use the browser's pathname for the route (/gigs, /dashboard) instead of
  // Flutter's default hash (#/gigs). This is what the server rewrite rules
  // (_redirects, netlify.toml, render.yaml) and the local preview server are
  // set up for. It is a no-op on platforms that are not the web.
  usePathUrlStrategy();
  // Ensure shared_preferences (web localStorage) is ready so a refresh keeps the session.
  try {
    await SharedPreferences.getInstance();
  } catch (_) {
    // In-memory fallback in TokenStorage covers tests / restricted contexts.
  }
  runApp(const ProviderScope(child: MusikaApp(showSplash: true)));
}
