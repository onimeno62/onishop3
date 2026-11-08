// Typed view over the generated SQL bundle (see tool/generate_migrations.dart).
//
// The generated bundle is the only place SQL text lives on the Dart side; the
// authoritative source of truth stays `database/migrations/` and `database/seeds/`.

/// One ordered SQL script (migration or seed) bundled from the repo.
class SqlScript {
  const SqlScript({
    required this.version,
    required this.name,
    required this.sha256,
    required this.sql,
  });

  /// 0001..0020 for migrations; leading file number for seeds.
  final int version;
  final String name;
  final String sha256;
  final String sql;
}

/// Provides the ordered migration and seed scripts to the [MigrationRunner].
abstract class MigrationsSource {
  const MigrationsSource();

  List<SqlScript> get migrations;
  List<SqlScript> get seeds;

  int get latestSchemaVersion =>
      migrations.isEmpty ? 0 : migrations.last.version;
}

/// The generated bundle (lib/core/database/generated/migrations_bundle.dart).
class GeneratedMigrationsSource extends MigrationsSource {
  const GeneratedMigrationsSource(this.migrations, this.seeds);

  @override
  final List<SqlScript> migrations;

  @override
  final List<SqlScript> seeds;
}
