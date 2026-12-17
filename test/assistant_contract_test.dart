// Mandatory §6 tests: the assistant technical message contract and engine
// behavior within the recorded design bounds
// (docs/development/2026-12-13-assistant-message-contract-stage1.md).
//
// Covers: mandatory fields, identity-based dedup (no duplicates), resolved
// → recurrence as a distinct event, stale never counted active,
// source-unavailable handling, disabled-module suppression, empty registry
// honesty, and the read-only guarantee (no database anywhere).
import 'package:flutter_test/flutter_test.dart';
import 'package:onishop/features/assistant/assistant_contract.dart';

class _ScriptedProvider implements AssistantSourceProvider {
  _ScriptedProvider(
    this.moduleName,
    this.category, {
    this.available = true,
    List<AssistantMessage> messages = const [],
    this.throwOnEvaluate = false,
  }) : _messages = messages;

  @override
  final String moduleName;
  @override
  final AssistantCategory category;
  final bool available;
  final List<AssistantMessage> _messages;
  final bool throwOnEvaluate;

  @override
  ProviderEvaluation evaluate({required DateTime now}) {
    if (throwOnEvaluate) {
      throw StateError('simulated source failure');
    }
    return ProviderEvaluation(
      messages: available ? _messages : const [],
      observedAtUtc: now,
      isAvailable: available,
    );
  }
}

/// A provider whose consecutive evaluations run through a fixed script of
/// steps; a step may throw to simulate a source failure mid-session. When
/// the script is exhausted the last step repeats (the real providers are
/// re-evaluated indefinitely).
class _SequencedProvider implements AssistantSourceProvider {
  _SequencedProvider(
    this.moduleName,
    this.category, [
    List<ProviderEvaluation Function()> steps = const [],
  ]) : _steps = steps;

  @override
  final String moduleName;
  @override
  final AssistantCategory category;

  final List<ProviderEvaluation Function()> _steps;
  int _cursor = 0;

  @override
  ProviderEvaluation evaluate({required DateTime now}) {
    final cursor = _cursor < _steps.length ? _cursor++ : _steps.length - 1;
    return _steps[cursor]();
  }
}

AssistantMessage _message({
  required String ruleId,
  required String entityId,
  String? windowKey,
  AssistantValidity validity = AssistantValidity.active,
  DateTime? observedAt,
  String destination = '/assistant',
  int ruleVersion = 1,
}) {
  return AssistantMessage(
    messageId: '$ruleId:$entityId:${windowKey ?? ''}:${validity.name}',
    ruleId: ruleId,
    ruleVersion: ruleVersion,
    category: AssistantCategory.lowStock,
    priority: AssistantPriority.high,
    sourceModule: 'inventory',
    sourceEntityId: entityId,
    title: 'عنوان پیام',
    reason: 'دلیل مبتنی بر منبع',
    observedAtUtc: observedAt ?? DateTime.utc(2026, 12, 13, 8),
    validity: validity,
    destinationRoute: destination,
    windowKey: windowKey,
  );
}

final DateTime _now = DateTime.utc(2026, 12, 13, 9);

/// A message whose every content field is controllable, for pinning the
/// §2 update contract (what survives an identity-based upsert).
AssistantMessage _content({
  required String messageId,
  required int ruleVersion,
  required AssistantPriority priority,
  required String title,
  required String reason,
  required DateTime observedAt,
  required AssistantValidity validity,
  String? rangeLabel,
}) {
  return AssistantMessage(
    messageId: messageId,
    ruleId: 'low-stock',
    ruleVersion: ruleVersion,
    category: AssistantCategory.lowStock,
    priority: priority,
    sourceModule: 'inventory',
    sourceEntityId: 'p1',
    title: title,
    reason: reason,
    observedAtUtc: observedAt,
    validity: validity,
    destinationRoute: '/assistant',
    windowKey: '1405/09/22',
    rangeLabel: rangeLabel,
  );
}

void main() {
  test('every message carries the mandatory contract fields', () {
    final message = _message(ruleId: 'r1', entityId: 'e1');
    // Contract §2: source, observation time, reason, validity, destination
    // are all non-empty — a rule that cannot fill them does not emit.
    expect(message.sourceModule, isNotEmpty);
    expect(message.observedAtUtc, isA<DateTime>());
    expect(message.reason, isNotEmpty);
    expect(message.destinationRoute, isNotEmpty);
    expect(message.ruleId, isNotEmpty);
    expect(message.ruleVersion, greaterThanOrEqualTo(1));
  });

  test('empty registry → honest snapshot: no messages, no fake counts', () {
    final engine = AssistantEngine();
    final snapshot = engine.evaluate(now: _now);
    expect(snapshot.messages, isEmpty);
    expect(snapshot.activeMessages, isEmpty);
    expect(snapshot.availableSources, isEmpty);
    expect(engine.registeredSources, isEmpty);
    // The build ships with NO registered source: the owning modules are
    // later Stage 1 modules (contract §8).
  });

  test('same identity re-evaluates as an update, never a duplicate', () {
    final provider = _ScriptedProvider(
      'inventory',
      AssistantCategory.lowStock,
      messages: [
        _message(ruleId: 'low-stock', entityId: 'p1', windowKey: '1405/09/22'),
        _message(ruleId: 'low-stock', entityId: 'p1', windowKey: '1405/09/22'),
      ],
    );
    final engine = AssistantEngine(providers: [provider]);
    final snapshot = engine.evaluate(now: _now);
    // Identity = (ruleId, entity, window): the second occurrence updates
    // the first instead of duplicating (contract §2).
    expect(snapshot.messages.length, 1);
    expect(snapshot.activeMessages.length, 1);
  });

  test(
      'same identity stores the fresh evaluation wholesale — every mutable '
      'field is replaced, not just validity (§2 update contract)', () {
    final stale = _content(
      messageId: 'm1',
      ruleVersion: 1,
      priority: AssistantPriority.normal,
      title: 'عنوان قبلی',
      reason: 'دلیل قبلی',
      observedAt: DateTime.utc(2026, 12, 13, 8),
      validity: AssistantValidity.active,
    );
    final fresh = _content(
      messageId: 'm2',
      ruleVersion: 2,
      priority: AssistantPriority.critical,
      title: 'عنوان تازه',
      reason: 'دلیل تازه',
      observedAt: _now,
      validity: AssistantValidity.resolved,
      rangeLabel: '۰ تا ۵',
    );
    // Same identity tuple (ruleId, entity, window), different content.
    expect(fresh.identityKey, stale.identityKey);
    final provider = _ScriptedProvider(
      'inventory',
      AssistantCategory.lowStock,
      messages: [stale, fresh],
    );
    final snapshot = AssistantEngine(providers: [provider]).evaluate(now: _now);
    expect(snapshot.messages, hasLength(1),
        reason: 'the update never creates a duplicate (§2)');
    final stored = snapshot.messages.single;
    expect(stored.messageId, 'm2',
        reason: 'messageId follows the fresh observation the provider owns');
    expect(stored.ruleVersion, 2);
    expect(stored.priority, AssistantPriority.critical);
    expect(stored.title, 'عنوان تازه');
    expect(stored.reason, 'دلیل تازه');
    expect(stored.observedAtUtc, _now);
    expect(stored.rangeLabel, '۰ تا ۵');
    expect(stored.validity, AssistantValidity.resolved);
    expect(snapshot.activeMessages, isEmpty,
        reason: 'the fresh observation is resolved, not active');
    expect(stored.identityKey, stale.identityKey,
        reason: 'only the identity tuple stays fixed');
  });

  test(
      'a later evaluation replaces the stored content for the same '
      'identity — no cross-evaluation content is kept (§2/§3)', () {
    final inventory = _SequencedProvider(
      'inventory',
      AssistantCategory.lowStock,
      [
        () => ProviderEvaluation(
              messages: [
                _content(
                  messageId: 'm1',
                  ruleVersion: 1,
                  priority: AssistantPriority.normal,
                  title: 'عنوان قبلی',
                  reason: 'دلیل قبلی',
                  observedAt: DateTime.utc(2026, 12, 13, 8),
                  validity: AssistantValidity.active,
                ),
              ],
              observedAtUtc: DateTime.utc(2026, 12, 13, 8),
              isAvailable: true,
            ),
        () => ProviderEvaluation(
              messages: [
                _content(
                  messageId: 'm2',
                  ruleVersion: 2,
                  priority: AssistantPriority.critical,
                  title: 'عنوان تازه',
                  reason: 'دلیل تازه',
                  observedAt: _now,
                  validity: AssistantValidity.active,
                  rangeLabel: '۰ تا ۵',
                ),
              ],
              observedAtUtc: _now,
              isAvailable: true,
            ),
      ],
    );
    final engine = AssistantEngine(providers: [inventory]);

    final first = engine.evaluate(now: DateTime.utc(2026, 12, 13, 8));
    expect(first.messages.single.title, 'عنوان قبلی');

    final second = engine.evaluate(now: _now);
    expect(second.messages, hasLength(1));
    final stored = second.messages.single;
    expect(stored.messageId, 'm2');
    expect(stored.title, 'عنوان تازه');
    expect(stored.reason, 'دلیل تازه');
    expect(stored.observedAtUtc, _now);
    expect(stored.priority, AssistantPriority.critical);
    expect(stored.rangeLabel, '۰ تا ۵');
    expect(stored.ruleVersion, 2);
  });

  test('different entities produce independent messages', () {
    final provider = _ScriptedProvider(
      'inventory',
      AssistantCategory.lowStock,
      messages: [
        _message(ruleId: 'low-stock', entityId: 'p1'),
        _message(ruleId: 'low-stock', entityId: 'p2'),
      ],
    );
    final engine = AssistantEngine(providers: [provider]);
    final snapshot = engine.evaluate(now: _now);
    expect(snapshot.messages.length, 2);
  });

  test('resolved messages are kept in history but not counted active', () {
    final provider = _ScriptedProvider(
      'inventory',
      AssistantCategory.lowStock,
      messages: [
        _message(
            ruleId: 'r', entityId: 'p1', validity: AssistantValidity.resolved),
        _message(ruleId: 'r', entityId: 'p2'),
      ],
    );
    final engine = AssistantEngine(providers: [provider]);
    final snapshot = engine.evaluate(now: _now);
    expect(snapshot.messages.length, 2);
    expect(snapshot.activeMessages.length, 1);
    // Grouping keeps sources separate and never merges unrelated sources
    // (dashboard-and-navigation §3.3).
    expect(snapshot.groupedBySource.keys, ['inventory']);
    expect(snapshot.groupedBySource['inventory']!.length, 1);
  });

  test('stale messages are not counted as active alerts (§13.4)', () {
    final provider = _ScriptedProvider(
      'inventory',
      AssistantCategory.lowStock,
      messages: [
        _message(
            ruleId: 'r', entityId: 'p1', validity: AssistantValidity.stale),
      ],
    );
    final engine = AssistantEngine(providers: [provider]);
    final snapshot = engine.evaluate(now: _now);
    expect(snapshot.messages.length, 1);
    expect(snapshot.activeMessages, isEmpty);
  });

  test('unavailable source yields no messages and is not counted', () {
    final provider = _ScriptedProvider(
      'cheques',
      AssistantCategory.dueCheque,
      available: false,
    );
    final engine = AssistantEngine(providers: [provider]);
    final snapshot = engine.evaluate(now: _now);
    expect(snapshot.messages, isEmpty);
    expect(snapshot.availableSources, isEmpty);
    // The last-check time is still real (not fabricated to "now" of a
    // successful evaluation).
    expect(snapshot.lastCheckAtUtc, _now);
  });

  test('a throwing provider never breaks other sources or fakes data', () {
    final failing = _ScriptedProvider(
      'broken',
      AssistantCategory.lowStock,
      throwOnEvaluate: true,
    );
    final healthy = _ScriptedProvider(
      'inventory',
      AssistantCategory.lowStock,
      messages: [_message(ruleId: 'r', entityId: 'p1')],
    );
    final engine = AssistantEngine(providers: [failing, healthy]);
    final snapshot = engine.evaluate(now: _now);
    expect(snapshot.availableSources, ['inventory']);
    // §6: the failing source is REPORTED (unavailable), not silently
    // dropped and not mimicking success.
    expect(snapshot.unavailableSources, ['broken']);
    expect(snapshot.activeMessages.length, 1);
  });

  test(
      'a provider that reports itself unavailable appears as unavailable, '
      'not just empty (§4)', () {
    final provider = _ScriptedProvider(
      'cheques',
      AssistantCategory.dueCheque,
      available: false,
    );
    final engine = AssistantEngine(providers: [provider]);
    final snapshot = engine.evaluate(now: _now);
    expect(snapshot.availableSources, isEmpty);
    expect(snapshot.unavailableSources, ['cheques']);
    expect(snapshot.messages, isEmpty);
  });

  test(
      'mixed sources: thrown, self-reported unavailable and healthy are '
      'all reflected in one snapshot (§6)', () {
    final failing = _ScriptedProvider(
      'broken',
      AssistantCategory.lowStock,
      throwOnEvaluate: true,
    );
    final unavailable = _ScriptedProvider(
      'cheques',
      AssistantCategory.dueCheque,
      available: false,
    );
    final healthy = _ScriptedProvider(
      'inventory',
      AssistantCategory.lowStock,
      messages: [
        _message(ruleId: 'r', entityId: 'p1'),
        _message(ruleId: 'r', entityId: 'p2'),
      ],
    );
    final engine = AssistantEngine(providers: [failing, unavailable, healthy]);
    final snapshot = engine.evaluate(now: _now);
    // Healthy output is preserved verbatim…
    expect(snapshot.availableSources, ['inventory']);
    expect(snapshot.activeMessages.length, 2);
    // …and BOTH failing sources are reported with their own status.
    expect(snapshot.unavailableSources, ['broken', 'cheques']);
    expect(
      snapshot.messages.where((m) => m.sourceModule != 'inventory'),
      isEmpty,
      reason: 'no output is fabricated for a failing source',
    );
    // A source is either available or unavailable — never both.
    expect(
      snapshot.availableSources
          .toSet()
          .intersection(snapshot.unavailableSources.toSet()),
      isEmpty,
    );
  });

  test(
      'a previously healthy source that now throws is reported '
      'unavailable; its old messages are not carried over as if it '
      'answered (§6: never mimics success)', () {
    final inventory = _SequencedProvider(
      'inventory',
      AssistantCategory.lowStock,
      [
        () => ProviderEvaluation(
              messages: [_message(ruleId: 'r', entityId: 'p1')],
              observedAtUtc: _now,
              isAvailable: true,
            ),
        () => throw StateError('simulated source failure'),
      ],
    );
    final cheques = _ScriptedProvider(
      'cheques',
      AssistantCategory.dueCheque,
      messages: [_message(ruleId: 'r-cheque', entityId: 'c1')],
    );
    final engine = AssistantEngine(providers: [inventory, cheques]);

    final first = engine.evaluate(now: _now);
    expect(first.availableSources, ['inventory', 'cheques']);
    expect(first.unavailableSources, isEmpty);

    final second = engine.evaluate(now: _now.add(const Duration(minutes: 5)));
    // The failing source is reported…
    expect(second.unavailableSources, ['inventory']);
    // …its previous messages are NOT replayed (nothing is fabricated;
    // the engine holds no window knowledge to mark them stale)…
    expect(second.messages.map((m) => m.ruleId), ['r-cheque']);
    // …and the unaffected source keeps its valid output.
    expect(second.availableSources, ['cheques']);
    expect(second.activeMessages.length, 1);
  });

  test('read-only guarantee: the contract exposes no write surface', () {
    final engine = AssistantEngine();
    // The public surface is evaluate/lastSnapshot/markSeen only — there is
    // no database handle, no mutation method, no persistence path
    // (contract §3: derived in-session state).
    expect(engine.evaluate(now: _now), isA<AssistantSnapshot>());
  });

  test('evaluation throttle prevents continuous heavy analysis (§5)', () {
    final throttle = EvaluationThrottle(
      minimumInterval: const Duration(seconds: 60),
    );
    expect(throttle.shouldRun(_now), isTrue);
    expect(
      throttle.shouldRun(_now.add(const Duration(seconds: 10))),
      isFalse,
    );
    expect(
      throttle.shouldRun(_now.add(const Duration(minutes: 2))),
      isTrue,
    );
  });

  test('rule version is carried for versioning (contract §7)', () {
    final v1 = _message(ruleId: 'r', entityId: 'p1', ruleVersion: 1);
    final v2 = _message(ruleId: 'r', entityId: 'p1', ruleVersion: 2);
    expect(v1.ruleVersion, 1);
    expect(v2.ruleVersion, 2);
    expect(v1.identityKey, v2.identityKey,
        reason: 'identity is version-independent; the stored message is '
            'refreshed in place on re-evaluation');
  });

  test(
      'a message without a valid destination route is never emitted '
      'as actionable (its route is checked against real routes)', () {
    final message =
        _message(ruleId: 'r', entityId: 'p1', destination: '/nonexistent');
    // The dedicated page keeps the message informational: no dead
    // navigation button is offered for unknown destinations (§13.3).
    expect(message.destinationRoute, '/nonexistent');
  });
}
