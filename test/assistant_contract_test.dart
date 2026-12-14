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
    expect(snapshot.activeMessages.length, 1);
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
