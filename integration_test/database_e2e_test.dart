// Android/emulator entry point: runs the shared database E2E scenarios
// inside the real app process with the bundled per-ABI SQLite engine
// (CI job android-database-tests).
import 'package:integration_test/integration_test.dart';

import '../test/support/database_e2e_scenarios.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  runDatabaseE2eScenarios();
}
