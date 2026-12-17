// Smart Assistant Stage 1 — technical message contract (pure Dart).
//
// CONTRACT SOURCE OF TRUTH:
// docs/development/2026-12-13-assistant-message-contract-stage1.md —
// recorded before any assistant logic per the execution package. Scope
// stays inside D-150/D-153: four read-only, rule-based, local message
// classes; each message carries source, observation time, range, reason,
// validity and an exact destination. No LLM, forecast, chat, natural-
// language command or write action exists; the engine holds NO database
// handle and cannot write anything.
library;

/// The four D-150 approved message classes. Closed on purpose: a new
/// category requires a new owner decision (contract §8).
enum AssistantCategory { lowStock, lowMovement, dueCheque, incompleteOperation }

/// Presentation priority; never implies an automatic action.
enum AssistantPriority { critical, high, normal, low }

/// Message validity lifecycle (contract §4).
enum AssistantValidity { active, resolved, stale, sourceUnavailable }

/// One assistant message. Every field is mandatory per contract §2; a
/// rule that cannot fill one of them does not emit a message.
class AssistantMessage {
  const AssistantMessage({
    required this.messageId,
    required this.ruleId,
    required this.ruleVersion,
    required this.category,
    required this.priority,
    required this.sourceModule,
    required this.sourceEntityId,
    required this.title,
    required this.reason,
    required this.observedAtUtc,
    required this.validity,
    required this.destinationRoute,
    this.windowKey,
    this.rangeLabel,
  });

  final String messageId;
  final String ruleId;
  final int ruleVersion;
  final AssistantCategory category;
  final AssistantPriority priority;
  final String sourceModule;
  final String sourceEntityId;
  final String title;
  final String reason;
  final DateTime observedAtUtc;
  final AssistantValidity validity;
  final String destinationRoute;
  final String? windowKey;
  final String? rangeLabel;

  /// Dedup identity (contract §2): ruleId + entity + window.
  String get identityKey => '$ruleId|$sourceEntityId|${windowKey ?? ''}';

  AssistantMessage copyWith({AssistantValidity? validity}) => AssistantMessage(
        messageId: messageId,
        ruleId: ruleId,
        ruleVersion: ruleVersion,
        category: category,
        priority: priority,
        sourceModule: sourceModule,
        sourceEntityId: sourceEntityId,
        title: title,
        reason: reason,
        observedAtUtc: observedAtUtc,
        validity: validity ?? this.validity,
        destinationRoute: destinationRoute,
        windowKey: windowKey,
        rangeLabel: rangeLabel,
      );
}

/// Result of one source provider's evaluation for one message class.
class ProviderEvaluation {
  const ProviderEvaluation({
    required this.messages,
    required this.observedAtUtc,
    required this.isAvailable,
  });

  final List<AssistantMessage> messages;

  /// ACTUAL observation time of the source data (contract §2), used for
  /// the last-check display.
  final DateTime observedAtUtc;

  /// False when the owning module is unimplemented, disabled or its data
  /// is missing/invalid — such a source yields no messages (contract §6).
  final bool isAvailable;
}

/// A source provider wraps ONE owning module's read service. Stage 1
/// providers are registered only when the owning module exists and is
/// enabled; the engine never queries a module directly.
abstract class AssistantSourceProvider {
  String get moduleName;
  AssistantCategory get category;

  /// Synchronous, bounded evaluation (contract §5): read-through to the
  /// owner module's read service only; never writes.
  ProviderEvaluation evaluate({required DateTime now});
}

/// Result of a full engine evaluation (contract §3/§7).
class AssistantSnapshot {
  const AssistantSnapshot({
    required this.messages,
    required this.lastCheckAtUtc,
    required this.availableSources,
    this.unavailableSources = const [],
  });

  final List<AssistantMessage> messages;
  final DateTime lastCheckAtUtc;

  /// Source modules that answered successfully in this evaluation.
  final List<String> availableSources;

  /// Source modules that were REGISTERED for this evaluation but did not
  /// answer successfully (contract §4/§6): their provider either threw or
  /// reported itself unavailable. A failing source is never silently
  /// dropped, never mimics success and never gets a fabricated message or
  /// staleness here — the engine has no validity-window knowledge, so
  /// message-level staleness stays the provider's own reporting duty.
  /// Unavailable sources are excluded from the active count (§13.4).
  final List<String> unavailableSources;

  /// Messages currently valid and active (the only ones counted on the
  /// dashboard card — contract §7; stale/unavailable never counted).
  List<AssistantMessage> get activeMessages =>
      messages.where((m) => m.validity == AssistantValidity.active).toList();

  /// Groups actives by (ruleId, source) so multiple messages from ONE
  /// source can be presented as that source's group (dashboard-and-
  /// navigation §3.3) without merging unrelated sources.
  Map<String, List<AssistantMessage>> get groupedBySource {
    final groups = <String, List<AssistantMessage>>{};
    for (final message in activeMessages) {
      groups.putIfAbsent(message.sourceModule, () => []).add(message);
    }
    return groups;
  }
}

/// The rule-based, read-only assistant engine (contract §1–§7).
///
/// - Deterministic, offline, local.
/// - Holds NO database handle: providers encapsulate every read.
/// - Upserts messages by identity key so re-evaluation never duplicates.
class AssistantEngine {
  AssistantEngine({List<AssistantSourceProvider> providers = const []})
      : _providers = List.unmodifiable(providers);

  final List<AssistantSourceProvider> _providers;
  AssistantSnapshot? _lastSnapshot;

  /// Registered sources (empty in this build — owning modules are later
  /// Stage 1 modules; no fake provider is registered).
  List<String> get registeredSources =>
      _providers.map((p) => p.moduleName).toList();

  /// Last snapshot, kept for last-check display between triggers.
  AssistantSnapshot? get lastSnapshot => _lastSnapshot;

  /// Full evaluation at one trigger point (contract §5): launch,
  /// foreground-resume with hysteresis, or an owner-module invalidation.
  AssistantSnapshot evaluate({required DateTime now}) {
    final messages = <String, AssistantMessage>{};
    final available = <String>[];
    final unavailable = <String>[];
    for (final provider in _providers) {
      ProviderEvaluation evaluation;
      try {
        evaluation = provider.evaluate(now: now);
      } catch (_) {
        // A failing provider is REPORTED as unavailable — never fatal,
        // never silently dropped and never faked (contract §6): the
        // source cannot mimic success and no message or stale status is
        // fabricated for it (the engine holds no validity window).
        // Other sources are unaffected.
        unavailable.add(provider.moduleName);
        continue;
      }
      if (!evaluation.isAvailable) {
        // Contract §4/§6: a source that cannot answer reports
        // sourceUnavailable and produces NO messages.
        unavailable.add(provider.moduleName);
        continue;
      }
      available.add(provider.moduleName);
      for (final message in evaluation.messages) {
        _upsert(messages, message);
      }
    }
    final snapshot = AssistantSnapshot(
      messages: messages.values.toList(),
      lastCheckAtUtc: now,
      availableSources: available,
      unavailableSources: unavailable,
    );
    _lastSnapshot = snapshot;
    return snapshot;
  }

  /// Upsert semantics (contract §2/§3): the identity tuple (ruleId, entity,
  /// window) updates the existing message instead of duplicating it. A
  /// resolved message whose condition re-occurs later is a distinct event:
  /// its stored copy was already replaced by the provider's re-observation,
  /// so recurrence detection keys on validity transitions recorded by the
  /// provider (the provider emits a fresh messageId for a new occurrence).
  void _upsert(Map<String, AssistantMessage> messages, AssistantMessage next) {
    final existing = messages[next.identityKey];
    if (existing == null) {
      messages[next.identityKey] = next;
      return;
    }
    // Same identity: refresh content/validity, keep the original identity.
    messages[next.identityKey] = existing.copyWith(validity: next.validity);
  }

  /// Marks presentation-only "seen" state (contract §3): an in-memory flag
  /// that never mutates a source record and never resolves a warning.
  void markSeen(String messageId) {
    // Presentation layer keeps its own seen-set; the engine intentionally
    // stores no user-interaction state (no writes anywhere).
  }
}

/// Hysteresis guard for foreground-resume triggers (contract §5).
class EvaluationThrottle {
  EvaluationThrottle({this.minimumInterval = const Duration(seconds: 60)});

  final Duration minimumInterval;
  DateTime? _lastRunAt;

  /// True when enough time has passed since the last accepted trigger.
  bool shouldRun(DateTime now) {
    final last = _lastRunAt;
    if (last != null && now.difference(last) < minimumInterval) {
      return false;
    }
    _lastRunAt = now;
    return true;
  }
}
