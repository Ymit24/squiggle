import 'package:web/web.dart';

/// Read by the inline script in web/index.html.
const _storageKey = 'squiggle.themeMode';

/// Stores the theme mode for the next page load's splash.
void rememberSplashTheme(String? themeMode) =>
    window.localStorage.setItem(_storageKey, themeMode ?? 'system');
