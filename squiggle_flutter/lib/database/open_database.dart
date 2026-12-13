// Opens the platform's persistent app database: SQLite on disk for desktop,
// SQLite compiled to WebAssembly over browser storage for web.
export 'package:squiggle_flutter/database/open_database_native.dart'
    if (dart.library.js_interop) 'package:squiggle_flutter/database/open_database_web.dart'
    show openAppDatabase;
