import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:squiggle_flutter/app/app_router.dart';
import 'package:squiggle_flutter/collab/collab.dart';
import 'package:squiggle_flutter/database/app_database.dart';
import 'package:squiggle_flutter/editor/editor_context.dart';
import 'package:squiggle_flutter/repositories/active_document_coordinator.dart';
import 'package:squiggle_flutter/repositories/document_list_notifier.dart';
import 'package:squiggle_flutter/repositories/document_thumbnails.dart';
import 'package:squiggle_flutter/repositories/image_repository.dart';
import 'package:squiggle_flutter/theme/squiggle_theme.dart';
import 'package:squiggle_flutter/widgets/preference_builder.dart';

class SquiggleApp extends StatelessWidget {
  const SquiggleApp({
    super.key,
    required this.appRouter,
    required this.imageRepository,
    required this.context,
    required this.database,
    required this.documentList,
    required this.activeDocument,
  });

  final AppRouter appRouter;
  final ImageRepository imageRepository;
  final EditorContext context;
  final AppDatabase database;
  final DocumentListNotifier documentList;
  final ActiveDocumentCoordinator activeDocument;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: this.context,
      child: RepositoryProvider(
        create: (context) => imageRepository,
        dispose: (repository) => repository.dispose(),
        child: RepositoryProvider(
          create: (context) => database,
          dispose: (database) => database.close(),
          child: RepositoryProvider(
            create: (context) => DocumentThumbnails(
              documentsDao: database.documentsDao,
              activeDocument: activeDocument,
              images: imageRepository,
            ),
            child: ChangeNotifierProvider(
              create: (context) => documentList,
              child: ChangeNotifierProvider(
                create: (context) => activeDocument,
                child: ChangeNotifierProvider(
                  create: (context) => Collab(
                    context: this.context,
                    activeDocument: activeDocument,
                    imageRepository: imageRepository,
                  ),
                  child: PreferenceBuilder(
                    preferenceKey: 'themeMode',
                    initialValue: 'system',
                    builder: (context, value) => MaterialApp.router(
                      title: 'Squiggle',
                      theme: SquiggleThemeData.light(),
                      darkTheme: SquiggleThemeData.dark(),
                      themeMode: _themeMode(value),
                      debugShowCheckedModeBanner: false,
                      routerConfig: appRouter.config(
                        deepLinkBuilder: _initialDeepLink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  ThemeMode _themeMode(String? value) => switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  /// Starts on the active document instead of the library. The coordinator
  /// creates a blank document when none exist, so this also covers first run.
  DeepLink _initialDeepLink(PlatformDeepLink deepLink) {
    final id = activeDocument.activeId;
    return deepLink.initial && id != null
        ? DeepLink.single(EditorRoute(id: id))
        : deepLink;
  }
}
