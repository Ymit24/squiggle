// Remembers the theme mode where web/index.html can read it before Flutter
// starts, so the loading splash matches the app. Does nothing off the web.
export 'package:squiggle_flutter/app/splash_theme_native.dart'
    if (dart.library.js_interop) 'package:squiggle_flutter/app/splash_theme_web.dart'
    show rememberSplashTheme;
