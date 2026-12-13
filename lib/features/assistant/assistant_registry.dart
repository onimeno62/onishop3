// Assistant engine bootstrap for Module 2 (contract §8).
//
// In this build the four owning modules (products/inventory, cheques,
// documents) are later Stage 1 modules, so NO source provider is
// registered and no message can exist. The registry keeps the wiring
// point for later modules: a provider is added only when its owning
// module's read service exists AND the module is enabled (SKILL rule 9).
library;

import 'assistant_contract.dart';

/// Builds the engine with the providers valid for the current module
/// state. This build: an empty registry — the dashboard card and the
/// dedicated page render their honest empty/disabled states.
AssistantEngine buildAssistantEngine() => AssistantEngine(providers: const []);

/// Route ids a message destination must point at to be shown as an action.
/// Destinations without a real route keep the message informational with
/// an explanation (smart-assistant-stage1.md §13.3); no dead buttons.
const Set<String> assistantRealRoutes = <String>{
  '/assistant',
  '/settings',
  '/settings/modules',
  '/more',
};
