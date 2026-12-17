// Shared test harness for the Module 2 shell widget tests: a file-backed
// app database with bootstrap plus a wired AppServices bundle, pumpable
// under a Persian RTL MaterialApp.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/app/app_scope.dart';
import 'package:onishop/app/theme/oni_tokens.dart';
import 'package:onishop/app/theme/theme_controller.dart';
import 'package:onishop/core/database/app_database.dart';
import 'package:onishop/core/database/bootstrap_service.dart';
import 'package:onishop/core/database/generated/migrations_bundle.dart'
    show kMigrations, kSeeds;
import 'package:onishop/core/database/migrations_source.dart';
import 'package:onishop/features/assistant/assistant_registry.dart';
import 'package:onishop/features/onboarding/onboarding_persistence.dart';
import 'package:onishop/features/settings/module_catalog_service.dart';
import 'package:onishop/features/settings/settings_service.dart';
import 'package:onishop/l10n/generated/app_localizations.dart';

import 'test_db.dart';

final GeneratedMigrationsSource shellMigrationsSource =
    GeneratedMigrationsSource(kMigrations, kSeeds);

/// A fully wired post-bootstrap services bundle over a temp database.
class ShellHarness {
  ShellHarness._(this.directory, this.file, this.opened, this.services);

  final Directory directory;
  final File file;
  final OpenedDatabase opened;
  final AppServices services;

  AppDatabase get db => opened.database;
  SettingsService get settings => services.settings!;
  ModuleCatalogService get modules => services.modules!;

  /// Opens a bootstrapped (or bare) database so tests can exercise either
  /// the FIRST-RUN path (no store rows → resolveForStore returns null) or
  /// the returning-user shell.
  static Future<ShellHarness> create({
    bool bootstrapped = true,
    String storeName = 'فروشگاه آزمون',
  }) async {
    final dir = Directory.systemTemp.createTempSync('onishop_shell_test');
    final file = File('${dir.path}/store.db');
    OpenedDatabase? opened;
    try {
      // backgroundIsolate:false keeps queries in the test zone — widget
      // tests run in a fake-async environment where isolate replies are
      // never delivered (drift's recommended synchronous test executor).
      opened = await AppDatabase.open(
        file,
        source: shellMigrationsSource,
        backgroundIsolate: false,
      );
      if (bootstrapped) {
        await InitialStoreBootstrap(opened.database).run(
          storeName: storeName,
          defaultWarehouseName: 'موجودی فروشگاه',
          today: testToday,
        );
      }
      final theme = ThemeController();
      AppServices? services;
      if (bootstrapped) {
        services = await AppServices.resolveForStore(
          database: opened.database,
          theme: theme,
        );
      } else {
        services = AppServices(
          database: opened.database,
          onboarding: OnboardingPersistence(opened.database),
          assistantEngine: buildAssistantEngine(),
          theme: theme,
        );
      }
      return ShellHarness._(dir, file, opened, services!);
    } catch (error, stack) {
      // Failure path of create(): the ORIGINAL error always surfaces —
      // rethrow below preserves it with its own stack. Cleanup (close
      // first, delete only after a successful close) runs here too, but a
      // cleanup failure is recorded, never swapped for the original.
      final OpenedDatabase? openedSoFar = opened;
      await cleanupAfterFailure(
        openedSoFar == null
            ? () => _deleteTempDir(dir)
            : () => _release(openedSoFar, dir),
        error,
        stack,
      );
      rethrow;
    }
  }

  /// Shared cleanup sequence: close the drift connection FIRST, then delete
  /// the temporary directory — and the delete only runs when close()
  /// succeeded. An open sqlite connection holds handles to store.db and its
  /// WAL/-shm siblings inside [dir], so deleting without a successful close
  /// would race the connection (and fail outright on Windows).
  ///
  /// Errors are never hidden: [dispose] lets a failed close or delete reach
  /// its tear-down, and the create() failure path records them through
  /// [cleanupAfterFailure] while rethrowing the ORIGINAL error.
  static Future<void> _release(OpenedDatabase opened, Directory dir) =>
      cleanupSequence(
        closeDatabase: opened.database.close,
        deleteDirectory: () => _deleteTempDir(dir),
      );

  /// The close → delete ordering with injectable steps, so tests can fail
  /// either side and pin the contract: the directory is deleted ONLY after
  /// the database close succeeded, and both errors propagate.
  @visibleForTesting
  static Future<void> cleanupSequence({
    required Future<void> Function() closeDatabase,
    required Future<void> Function() deleteDirectory,
  }) async {
    await closeDatabase();
    await deleteDirectory();
  }

  static Future<void> _deleteTempDir(Directory dir) async {
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
    }
  }

  /// Failure path of create(): run [cleanup] while an original failure is
  /// already propagating. The ORIGINAL error always wins — a cleanup
  /// failure never replaces it; it is recorded here (debugPrint) and the
  /// caller rethrows the original unchanged.
  @visibleForTesting
  static Future<void> cleanupAfterFailure(
    Future<void> Function() cleanup,
    Object originalError, [
    StackTrace? originalStack,
  ]) async {
    try {
      await cleanup();
    } catch (cleanupError, cleanupStack) {
      debugPrint(
        'ShellHarness: cleanup failed while an original failure was already '
        'propagating; the ORIGINAL error is rethrown unchanged.\n'
        '  cleanup error: $cleanupError\n'
        '  cleanup stack:\n$cleanupStack\n'
        '  original error: $originalError\n'
        '  original stack:\n$originalStack',
      );
    }
  }

  /// Closes the database and removes the temporary directory.
  ///
  /// Returns a Future so every tear-down (`addTearDown(harness.dispose)`)
  /// waits for the FULL sequence: drift decrements its debug build counter
  /// inside close(), and the directory is only removed once the connection
  /// is really gone. Keeping close() balanced per construction is also what
  /// silences drift's debug warning "created the database class AppDatabase
  /// multiple times".
  ///
  /// Errors are NOT hidden: a failed close or delete propagates to the
  /// tear-down and fails the owning test loudly instead of leaking the
  /// connection or the directory.
  Future<void> dispose() => _release(opened, directory);
}

/// Pumps a widget inside the same environment the real app uses: Persian
/// RTL localizations and the D-146 light theme.
///
/// Every call rebuilds the subtree under a fresh key so repeated pumps
/// create a NEW page state (a same-type root otherwise reuses the old
/// element state and shows stale loaded values).
Future<void> pumpShellApp(
  WidgetTester tester,
  ShellHarness harness,
  Widget child,
) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('fa'),
      theme: OniTokens.light.themeData(),
      darkTheme: OniTokens.dark.themeData(),
      home: AppScope(
        services: harness.services,
        child: KeyedSubtree(
          key: UniqueKey(),
          child: child,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
