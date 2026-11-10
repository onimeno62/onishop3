// Code generator: bundles the authoritative SQL of this repository into Dart.
//
// Single source of truth is `database/migrations/*.sql` and `database/seeds/*.sql`.
// This tool reads those files directly; it never rewrites them. CI regenerates
// the bundle and fails on any drift between repo files and the committed bundle.
//
// Run: dart run tool/generate_migrations.dart
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

const _repoRoot = '.';
const _migrationDir = '$_repoRoot/database/migrations';
const _seedDir = '$_repoRoot/database/seeds';
const _outFile =
    '$_repoRoot/lib/core/database/generated/migrations_bundle.dart';

final _versionPattern = RegExp(r'^(\d{4})_([a-z_0-9]+)\.sql$');

class _FileEntry {
  _FileEntry(this.version, this.name, this.sql, this.sha256);
  final int version;
  final String name;
  final String sql;
  final String sha256;
}

void main() {
  final migrations = _collect(_migrationDir, isMigration: true);
  final seeds = _collect(_seedDir, isMigration: false);

  final buffer = StringBuffer()
    ..writeln('// GENERATED FILE - DO NOT EDIT BY HAND.')
    ..writeln('// Regenerate with: dart run tool/generate_migrations.dart')
    ..writeln(
        '// Source of truth: database/migrations/*.sql and database/seeds/*.sql.')
    ..writeln(
        '// CI regenerates this file and fails when it differs from the repo files.')
    ..writeln("import '../migrations_source.dart';")
    ..writeln()
    ..writeln('const List<SqlScript> kMigrations = <SqlScript>[');
  for (final m in migrations) {
    buffer
      ..writeln('  SqlScript(')
      ..writeln('      version: ${m.version},')
      ..writeln("      name: '${m.name}',")
      ..writeln("      sha256: '${m.sha256}',")
      ..writeln('      sql: ${jsonEncode(m.sql)}),');
  }
  buffer
    ..writeln('];')
    ..writeln()
    ..writeln('const List<SqlScript> kSeeds = <SqlScript>[');
  for (final s in seeds) {
    buffer
      ..writeln('  SqlScript(')
      ..writeln('      version: ${s.version},')
      ..writeln("      name: '${s.name}',")
      ..writeln("      sha256: '${s.sha256}',")
      ..writeln('      sql: ${jsonEncode(s.sql)}),');
  }
  buffer
    ..writeln('];')
    ..writeln();

  Directory(dirname(_outFile)).createSync(recursive: true);
  File(_outFile).writeAsStringSync(buffer.toString());
  stderr.writeln('wrote $_outFile '
      '(${migrations.length} migrations, ${seeds.length} seeds)');
}

List<_FileEntry> _collect(String dir, {required bool isMigration}) {
  final files = <_FileEntry>[];
  final paths = Directory(dir)
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.sql'))
      .map((f) => f.path)
      .toList()
    ..sort();
  for (final path in paths) {
    final fileName = path.replaceAll('\\', '/').split('/').last;
    final sql = File(path).readAsStringSync();
    final digest = sha256.convert(utf8.encode(sql)).toString();
    if (isMigration) {
      final match = _versionPattern.firstMatch(fileName);
      if (match == null) {
        throw StateError('unexpected migration file name: $fileName');
      }
      files.add(
          _FileEntry(int.parse(match.group(1)!), match.group(2)!, sql, digest));
    } else {
      final version = int.parse(fileName.split('_').first);
      files.add(
          _FileEntry(version, fileName.replaceAll('.sql', ''), sql, digest));
    }
  }
  return files;
}

String dirname(String p) =>
    p.contains('/') ? p.substring(0, p.lastIndexOf('/')) : '.';
