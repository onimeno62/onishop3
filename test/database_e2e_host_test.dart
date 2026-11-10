// Host entry point: runs the shared database E2E scenarios against the
// system SQLite engine. The Android-emulator run of the same scenarios
// lives in integration_test/database_e2e_test.dart (CI job
// android-database-tests).
import 'package:flutter_test/flutter_test.dart';

import 'support/database_e2e_scenarios.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  runDatabaseE2eScenarios();
}
