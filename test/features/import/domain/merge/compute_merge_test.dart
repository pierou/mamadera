/// The M6 decision matrix: the merge rules are decided **here**, against a
/// pure function, before the transaction (M7) exists. The transaction is then
/// checked against the plan, not the other way round
/// (`docs/PLAN-v1.5.0.md` §8, `docs/PLAN-sync-phase-a.md` §3–§5).
///
/// Covered rules: latest-write-wins both directions, ties (D3), tombstones
/// travelling as rows (D4), baby re-parenting through the confirmed mapping,
/// the D17 satellite re-key (plan level + the transaction-contract map), the
/// profile rules (D10: the active profile is never merged, a mapped profile
/// is never inserted), the append-only journal, the app_settings carve-out
/// (D5), and the idempotency proof (a second run against the state the plan
/// produces writes nothing).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/core/services/uuid.dart';
import 'package:mamadera/features/import/domain/merge/compute_merge.dart';
import 'package:mamadera/features/import/domain/merge/local_rows.dart';
import 'package:mamadera/features/import/domain/merge/merge_plan.dart';
import 'package:mamadera/features/import/domain/repositories/import_repository.dart';
import 'package:mamadera/shared/domain/entities/quantity_unit.dart';

// ── Fixtures ──────────────────────────────────────────────────────────────

/// The "minted at apply time" stamp the simulator uses for legacy rows. It
/// must beat every file stamp in this file so a second run sees the file as
/// stale, never newer.
void main() {
  const mintStamp = 9000000000000;

  final baseTime = DateTime.utc(2026, 1, 1);

  ImportedBabyProfile profile(
    String id, {
    String name = 'Alice',
    int birth = 1000,
    bool active = false,
    int? stamp,
  }) =>
      ImportedBabyProfile(
        id: id,
        name: name,
        birthDateEpochMs: birth,
        isActive: active,
        updatedAt: stamp,
      );

  ImportedTrackingEvent ev(
    String? uuid, {
    int id = 1,
    String? babyId = '',
    int? stamp,
    int? deletedAt,
  }) =>
      ImportedTrackingEvent(
        id: id,
        type: 'miam',
        timestamp: baseTime,
        duration: null,
        unit: QuantityUnit.ml,
        subtype: null,
        notes: null,
        wasteType: null,
        color: null,
        texture: null,
        babyId: babyId,
        quantity: 10,
        uuid: uuid,
        updatedAt: stamp,
        deletedAt: deletedAt,
      );

  ImportedMeasurement meas(
    String? uuid, {
    int id = 1,
    String? babyId = '',
    int? stamp,
    int? deletedAt,
  }) =>
      ImportedMeasurement(
        id: id,
        babyId: babyId,
        kind: 'weight',
        value: '3.5',
        unit: 'kg',
        recordedAt: baseTime,
        notes: null,
        uuid: uuid,
        updatedAt: stamp,
        deletedAt: deletedAt,
      );

  ImportedCustomReminder remind(
    int id, {
    String? uuid,
    String label = 'Vit',
    String babyId = '',
    int? stamp,
    int? deletedAt,
  }) =>
      ImportedCustomReminder(
        id: id,
        label: label,
        frequency: 'daily',
        babyId: babyId,
        completionSource: 'auto',
        subtypeValue: null,
        intervalDays: null,
        frequencyDate: null,
        uuid: uuid,
        updatedAt: stamp,
        deletedAt: deletedAt,
      );

  ImportedReminderSetting setting(
    String itemId, {
    String babyId = '',
    bool enabled = true,
    int? stamp,
  }) =>
      ImportedReminderSetting(
        babyId: babyId,
        itemId: itemId,
        enabled: enabled,
        updatedAt: stamp,
      );

  ImportedReminderDismissal dismissal(
    String itemId, {
    String babyId = '',
    int? stamp,
  }) =>
      ImportedReminderDismissal(
          babyId: babyId,
          itemId: itemId,
          dismissedAt: baseTime,
          updatedAt: stamp);

  ImportedReminderCompletion completion(
    String itemId, {
    String? uuid,
    String babyId = '',
    DateTime? at,
  }) =>
      ImportedReminderCompletion(
        babyId: babyId,
        itemId: itemId,
        completedAt: at ?? DateTime.utc(2026, 1, 2),
        uuid: uuid,
      );

  ParsedExport file({
    int formatVersion = 6,
    List<ImportedBabyProfile> profiles = const [],
    List<ImportedTrackingEvent> events = const [],
    List<ImportedMeasurement> measurements = const [],
    List<ImportedCustomReminder> reminders = const [],
    List<ImportedReminderSetting> settings = const [],
    List<ImportedReminderDismissal> dismissals = const [],
    List<ImportedReminderCompletion> completions = const [],
    List<ImportedAppSetting> appSettings = const [],
  }) =>
      ParsedExport(
        formatVersion: formatVersion,
        babyProfiles: profiles,
        trackingEvents: events,
        customReminders: reminders,
        reminderSettings: settings,
        reminderDismissals: dismissals,
        measurements: measurements,
        reminderCompletions: completions,
        appSettings: appSettings,
      );

  LocalUuidRow localEv(
    String uuid, {
    int stamp = 0,
    String? babyId = '',
    int? deletedAt,
    int? localId,
  }) =>
      LocalUuidRow(
        uuid: uuid,
        updatedAt: stamp,
        babyId: babyId,
        deletedAt: deletedAt,
        localId: localId,
      );

  LocalProfileRow localProfile(
    String id, {
    String name = 'Alice',
    int? birth = 1000,
    int stamp = 0,
  }) =>
      LocalProfileRow(
          id: id, name: name, birthDateEpochMs: birth, updatedAt: stamp);

  LocalCompositeRow localComp(String babyId, String itemId, int stamp) =>
      LocalCompositeRow(babyId: babyId, itemId: itemId, updatedAt: stamp);

  TableCounters t(MergePlan p, MergeTable table) => p.counters.byTable[table]!;

  // ── Rule 3: latest-write-wins, both directions ────────────────────────────

  group('latest-write-wins', () {
    test('a newer file row replaces the local row', () {
      final p = computeMerge(
        local: LocalRows(events: {'u1': localEv('u1', stamp: 100)}),
        file: file(events: [ev('u1', stamp: 200)]),
        profileAliases: const {},
      );
      expect(p.eventOps, hasLength(1));
      expect(p.eventOps.single.outcome, RowOutcome.update);
      expect(t(p, MergeTable.trackingEvents).updated, 1);
      expect(t(p, MergeTable.trackingEvents).conflictsFileWins, 1);
    });

    test('an older file row is a stale duplicate', () {
      final p = computeMerge(
        local: LocalRows(events: {'u1': localEv('u1', stamp: 200)}),
        file: file(events: [ev('u1', stamp: 100)]),
        profileAliases: const {},
      );
      expect(p.eventOps, isEmpty);
      expect(t(p, MergeTable.trackingEvents).skippedDuplicates, 1);
    });

    test('a file row with no local twin inserts', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(events: [ev('u1', stamp: 200)]),
        profileAliases: const {},
      );
      expect(p.eventOps.single.outcome, RowOutcome.insert);
      expect(t(p, MergeTable.trackingEvents).inserted, 1);
    });

    test('a legacy row (no uuid) always inserts, uuid to be minted', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(events: [ev(null, stamp: 100)]),
        profileAliases: const {},
      );
      expect(p.eventOps.single.outcome, RowOutcome.insert);
      expect(p.eventOps.single.row.uuid, isNull);
      expect(t(p, MergeTable.trackingEvents).inserted, 1);
    });
  });

  // ── Rule 3, ties: D3 ───────────────────────────────────────────────────────

  group('ties (D3)', () {
    test('a tie with identical state is a duplicate, not a conflict', () {
      final p = computeMerge(
        local: LocalRows(events: {'u1': localEv('u1', stamp: 200, babyId: '')}),
        file: file(events: [ev('u1', stamp: 200, babyId: '')]),
        profileAliases: const {},
      );
      expect(p.eventOps, isEmpty);
      expect(t(p, MergeTable.trackingEvents).skippedDuplicates, 1);
      expect(t(p, MergeTable.trackingEvents).conflictsLocalWins, 0);
    });

    test('a tie with different liveness: the local row wins, counted once', () {
      final p = computeMerge(
        local: LocalRows(
            events: {'u1': localEv('u1', stamp: 200, deletedAt: 200)}),
        file: file(events: [ev('u1', stamp: 200)]),
        profileAliases: const {},
      );
      expect(p.eventOps, isEmpty);
      expect(t(p, MergeTable.trackingEvents).conflictsLocalWins, 1);
    });

    test('a tie on a moved baby: the local row wins, counted once', () {
      final p = computeMerge(
        local:
            LocalRows(events: {'u1': localEv('u1', stamp: 200, babyId: 'lX')}),
        file: file(events: [ev('u1', stamp: 200, babyId: 'lY')]),
        profileAliases: const {},
      );
      expect(p.eventOps, isEmpty);
      expect(t(p, MergeTable.trackingEvents).conflictsLocalWins, 1);
    });

    test('a tie on a composite table is a duplicate (invisible divergence)',
        () {
      final p = computeMerge(
        local: LocalRows(
          reminderSettings: {
            LocalRows.compositeKey('', 'vitaminD'):
                localComp('', 'vitaminD', 200),
          },
        ),
        file: file(settings: [setting('vitaminD', stamp: 200)]),
        profileAliases: const {},
      );
      expect(p.settingsOps, isEmpty);
      expect(t(p, MergeTable.reminderSettings).skippedDuplicates, 1);
      expect(t(p, MergeTable.reminderSettings).conflictsLocalWins, 0);
    });
  });

  // ── Rule 4: tombstones travel as rows — D4 ────────────────────────────────

  group('tombstones (D4)', () {
    test('a newer file tombstone deletes the local row', () {
      final p = computeMerge(
        local: LocalRows(events: {'u1': localEv('u1', stamp: 100)}),
        file: file(events: [ev('u1', stamp: 200, deletedAt: 200)]),
        profileAliases: const {},
      );
      expect(p.eventOps.single.outcome, RowOutcome.tombstone);
      expect(t(p, MergeTable.trackingEvents).tombstoned, 1);
    });

    test('an older file tombstone loses to the newer local alive row', () {
      final p = computeMerge(
        local: LocalRows(events: {'u1': localEv('u1', stamp: 200)}),
        file: file(events: [ev('u1', stamp: 100, deletedAt: 100)]),
        profileAliases: const {},
      );
      expect(p.eventOps, isEmpty);
      expect(t(p, MergeTable.trackingEvents).skippedDuplicates, 1);
    });

    test('a newer alive file row revives a local tombstone', () {
      final p = computeMerge(
        local: LocalRows(
            events: {'u1': localEv('u1', stamp: 100, deletedAt: 100)}),
        file: file(events: [ev('u1', stamp: 200)]),
        profileAliases: const {},
      );
      expect(p.eventOps.single.outcome, RowOutcome.restore);
      expect(t(p, MergeTable.trackingEvents).restored, 1);
      expect(t(p, MergeTable.trackingEvents).conflictsFileWins, 1);
    });

    test('both sides tombstoned is a duplicate', () {
      final p = computeMerge(
        local: LocalRows(
            events: {'u1': localEv('u1', stamp: 100, deletedAt: 100)}),
        file: file(events: [ev('u1', stamp: 200, deletedAt: 200)]),
        profileAliases: const {},
      );
      expect(p.eventOps, isEmpty);
      expect(t(p, MergeTable.trackingEvents).skippedDuplicates, 1);
    });

    test('a file tombstone for a row this phone never had is skipped', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(events: [ev('u1', stamp: 200, deletedAt: 200)]),
        profileAliases: const {},
      );
      expect(p.eventOps, isEmpty);
      expect(t(p, MergeTable.trackingEvents).skippedTombstones, 1);
    });
  });

  // ── Rule 1: baby re-parenting ─────────────────────────────────────────────

  group('re-parenting', () {
    test('a mapped baby reparents file rows to the local profile', () {
      final p = computeMerge(
        local: LocalRows(profiles: {'lB': localProfile('lB')}),
        file: file(
          profiles: [profile('fA', stamp: 100)],
          events: [ev('u1', stamp: 200, babyId: 'fA')],
        ),
        profileAliases: const {'fA': 'lB'},
      );
      expect(p.eventOps.single.targetBabyId, 'lB');
      expect(p.counters.profilesMapped, 1);
    });

    test('a file id equal to a local id maps to itself and counts as mapped',
        () {
      final p = computeMerge(
        local: LocalRows(
          profiles: {'same': localProfile('same', stamp: 100)},
          events: {'u1': localEv('u1', stamp: 100, babyId: 'same')},
        ),
        file: file(
          profiles: [profile('same', stamp: 100)],
          events: [ev('u1', stamp: 100, babyId: 'same')],
        ),
        profileAliases: const {},
      );
      expect(p.counters.profilesMapped, 1);
      expect(t(p, MergeTable.trackingEvents).skippedDuplicates, 1);
    });

    test('an unmapped profile inserts, and its rows keep the file id', () {
      final p = computeMerge(
        local: LocalRows(profiles: {'lB': localProfile('lB')}),
        file: file(
          profiles: [profile('fC', name: 'Cleo', stamp: 300)],
          events: [ev('u1', stamp: 200, babyId: 'fC')],
        ),
        profileAliases: const {},
      );
      expect(p.profileInserts.single.row.id, 'fC');
      expect(p.profileInserts.single.targetId, isNull);
      expect(p.eventOps.single.targetBabyId, 'fC');
    });

    test('an orphan event stays an orphan', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(events: [ev('u1', stamp: 200, babyId: null)]),
        profileAliases: const {},
      );
      expect(p.eventOps.single.targetBabyId, isNull);
    });

    test('a row referencing a profile absent from the file keeps its reference',
        () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(events: [ev('u1', stamp: 200, babyId: 'ghost')]),
        profileAliases: const {},
      );
      expect(p.eventOps.single.targetBabyId, 'ghost');
    });

    test('a shared custom reminder stays shared', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(reminders: [remind(7, uuid: 'ru7', babyId: '', stamp: 100)]),
        profileAliases: const {},
      );
      expect(p.reminderOps.single.targetBabyId, '');
    });

    test('a satellite reparents its baby and re-keys its item', () {
      final p = computeMerge(
        local: LocalRows(
          profiles: {'lB': localProfile('lB')},
          customReminders: {
            'ru7': localEv('ru7', stamp: 100, babyId: '', localId: 42),
          },
        ),
        file: file(
          profiles: [profile('fA', stamp: 50)],
          reminders: [remind(7, uuid: 'ru7', babyId: '', stamp: 100)],
          settings: [setting('custom_7', babyId: 'fA', stamp: 200)],
        ),
        profileAliases: const {'fA': 'lB'},
      );
      expect(p.settingsOps.single.targetBabyId, 'lB');
      expect(p.settingsOps.single.finalItemId, 'custom_42');
      expect(t(p, MergeTable.reminderSettings).inserted, 1);
    });
  });

  // ── Rule 6: profiles — D10 ────────────────────────────────────────────────

  group('profiles (D10)', () {
    test('an unmapped profile arrives as an insert (is_active ignored, M7)',
        () {
      final p = computeMerge(
        local: LocalRows(profiles: {'lB': localProfile('lB')}),
        file: file(
            profiles: [profile('fC', name: 'Cleo', active: true, stamp: 300)]),
        profileAliases: const {},
      );
      expect(p.profileInserts.single.row.isActive, isTrue);
      expect(p.profileUpdates, isEmpty);
      expect(t(p, MergeTable.babyProfiles).inserted, 1);
    });

    test('a mapped profile is never inserted', () {
      final p = computeMerge(
        local: LocalRows(profiles: {'lB': localProfile('lB', stamp: 400)}),
        file: file(profiles: [profile('fA', stamp: 100)]),
        profileAliases: const {'fA': 'lB'},
      );
      expect(p.profileInserts, isEmpty);
      expect(p.counters.profilesMapped, 1);
    });

    test('a newer mapped profile edits name and birth date at the target', () {
      final p = computeMerge(
        local: LocalRows(
            profiles: {'lB': localProfile('lB', name: 'Old', stamp: 400)}),
        file: file(
            profiles: [profile('fA', name: 'New', birth: 2000, stamp: 500)]),
        profileAliases: const {'fA': 'lB'},
      );
      expect(p.profileUpdates.single.targetLocalId, 'lB');
      expect(p.profileUpdates.single.row.name, 'New');
      expect(t(p, MergeTable.babyProfiles).updated, 1);
      expect(t(p, MergeTable.babyProfiles).conflictsFileWins, 1);
    });

    test('an older mapped profile does not overwrite', () {
      final p = computeMerge(
        local: LocalRows(profiles: {'lB': localProfile('lB', stamp: 400)}),
        file: file(profiles: [profile('fA', name: 'New', stamp: 100)]),
        profileAliases: const {'fA': 'lB'},
      );
      expect(p.profileUpdates, isEmpty);
      expect(t(p, MergeTable.babyProfiles).skippedDuplicates, 1);
    });

    test('a profile tie with a different name: the local profile wins', () {
      final p = computeMerge(
        local: LocalRows(
            profiles: {'lB': localProfile('lB', name: 'Mine', stamp: 400)}),
        file: file(profiles: [profile('fA', name: 'Theirs', stamp: 400)]),
        profileAliases: const {'fA': 'lB'},
      );
      expect(p.profileUpdates, isEmpty);
      expect(t(p, MergeTable.babyProfiles).conflictsLocalWins, 1);
    });

    test('a malformed alias (target not a local id) inserts under the alias',
        () {
      final p = computeMerge(
        local: LocalRows(profiles: {'lB': localProfile('lB')}),
        file: file(profiles: [profile('fA', stamp: 100)]),
        profileAliases: const {'fA': 'no-such-local'},
      );
      expect(p.profileInserts.single.targetId, 'no-such-local');
      expect(p.profileInserts.single.row.id, 'fA');
    });
  });

  // ── Rule 2 (journal): append-only ─────────────────────────────────────────

  group('journal', () {
    test('a completion with a new uuid inserts', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(completions: [completion('vitaminD', uuid: 'cu1')]),
        profileAliases: const {},
      );
      expect(p.completionOps.single.targetBabyId, '');
      expect(t(p, MergeTable.reminderCompletions).inserted, 1);
    });

    test('a completion with a known uuid is a duplicate', () {
      final p = computeMerge(
        local: LocalRows(completionUuids: {'cu1'}),
        file: file(completions: [completion('vitaminD', uuid: 'cu1')]),
        profileAliases: const {},
      );
      expect(p.completionOps, isEmpty);
      expect(t(p, MergeTable.reminderCompletions).skippedDuplicates, 1);
    });

    test('a legacy completion dedupes on (baby, item, time)', () {
      final at = DateTime.utc(2026, 1, 2, 3, 4, 5);
      final key = LocalRows.completionKey('', 'vitaminD', at);
      final p = computeMerge(
        local: LocalRows(completionKeys: {key}),
        file: file(completions: [completion('vitaminD', at: at)]),
        profileAliases: const {},
      );
      expect(p.completionOps, isEmpty);
      expect(t(p, MergeTable.reminderCompletions).skippedDuplicates, 1);
    });

    test('a legacy completion without a local twin inserts', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(completions: [completion('vitaminD')]),
        profileAliases: const {},
      );
      expect(p.completionOps, hasLength(1));
      expect(p.completionOps.single.finalItemId, isNull);
    });

    test('a journal satellite without a D17 mapping is skipped (D16)', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(
          reminders: [remind(9, label: 'Legacy')],
          completions: [completion('custom_9')],
        ),
        profileAliases: const {},
      );
      expect(p.completionOps, isEmpty);
      expect(t(p, MergeTable.reminderCompletions).skippedSatellites, 1);
    });
  });

  // ── Rule 5: the D17 re-key map is part of the plan ────────────────────────

  group('D17 map', () {
    test('the map covers every uuid-bearing file reminder, mapped or not', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(
          reminders: [
            remind(7, uuid: 'ru7'),
            remind(8, uuid: 'ru8'),
            remind(9),
          ],
        ),
        profileAliases: const {},
      );
      expect(p.customSatelliteUuids, {7: 'ru7', 8: 'ru8'});
    });

    test('a satellite of a legacy reminder is skipped', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(
          reminders: [remind(9, label: 'Legacy')],
          settings: [setting('custom_9', stamp: 100)],
        ),
        profileAliases: const {},
      );
      expect(p.settingsOps, isEmpty);
      expect(t(p, MergeTable.reminderSettings).skippedSatellites, 1);
    });

    test('a satellite whose reminder is absent from the file is skipped', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(settings: [setting('custom_12', stamp: 100)]),
        profileAliases: const {},
      );
      expect(p.settingsOps, isEmpty);
      expect(t(p, MergeTable.reminderSettings).skippedSatellites, 1);
    });

    test('a malformed custom key is skipped, not written', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(settings: [setting('custom_abc', stamp: 100)]),
        profileAliases: const {},
      );
      expect(p.settingsOps, isEmpty);
      expect(t(p, MergeTable.reminderSettings).skippedSatellites, 1);
    });

    test(
        'a satellite of a file reminder the plan inserts keeps the file itemId',
        () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(
          reminders: [remind(8, uuid: 'ru8', stamp: 100)],
          settings: [setting('custom_8', babyId: '', stamp: 200)],
        ),
        profileAliases: const {},
      );
      expect(p.reminderOps.single.outcome, RowOutcome.insert);
      expect(p.settingsOps.single.finalItemId, isNull);
      expect(p.settingsOps.single.row.itemId, 'custom_8');
      expect(p.customSatelliteUuids, {8: 'ru8'});
    });
  });

  // ── Rule 7: app_settings is not read — D5 ─────────────────────────────────

  group('app_settings (D5)', () {
    test('a file whose only content is app_settings produces an empty plan',
        () {
      final p = computeMerge(
        local: LocalRows(profiles: {'lB': localProfile('lB')}),
        file:
            file(appSettings: const [ImportedAppSetting(key: 'k', value: 'v')]),
        profileAliases: const {},
      );
      expect(p.isEmpty, isTrue);
      expect(p.counters.hasChanges, isFalse);
    });
  });

  // ── Empty local database ──────────────────────────────────────────────────

  group('empty local database', () {
    test('a merge against nothing is a plain restore of the file rows', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(
          profiles: [profile('fA', stamp: 100)],
          events: [ev('u1', stamp: 200, babyId: 'fA')],
          measurements: [meas('mu1', stamp: 300)],
          reminders: [remind(7, uuid: 'ru7', stamp: 400)],
          settings: [setting('vitaminD', stamp: 500)],
          dismissals: [dismissal('vitaminD', stamp: 600)],
          completions: [completion('vitaminD', uuid: 'cu1')],
        ),
        profileAliases: const {},
      );
      expect(t(p, MergeTable.babyProfiles).inserted, 1);
      expect(t(p, MergeTable.trackingEvents).inserted, 1);
      expect(t(p, MergeTable.measurements).inserted, 1);
      expect(t(p, MergeTable.customReminders).inserted, 1);
      expect(t(p, MergeTable.reminderSettings).inserted, 1);
      expect(t(p, MergeTable.reminderDismissals).inserted, 1);
      expect(t(p, MergeTable.reminderCompletions).inserted, 1);
    });
  });

  // ── The idempotency proof (§8): a second run writes nothing ───────────────

  /// The M7 transaction, reduced to what the domain can see: it applies
  /// [plan] to [local] and returns the resulting [LocalRows].
  ///
  /// The fakes stand in for the autoincrement ids a real transaction would
  /// assign: every inserted uuid row gets a fresh id in the 1000+ range, and
  /// the D17 map resolves against those fakes exactly as it will against the
  /// real ids.
  LocalRows applyPlan(LocalRows local, MergePlan plan) {
    var nextFakeId = 1000;

    LocalUuidRow applyUuid({
      required String uuid,
      required LocalUuidRow? prev,
      required int? fileStamp,
      required String? targetBabyId,
      required bool tombstone,
      required int? fileDeletedAt,
    }) =>
        LocalUuidRow(
          uuid: uuid,
          updatedAt: fileStamp ?? mintStamp,
          babyId: targetBabyId,
          deletedAt: tombstone ? (fileDeletedAt ?? mintStamp) : null,
          localId: prev?.localId ?? ++nextFakeId,
        );

    final events = <String, LocalUuidRow>{}..addAll(local.events);
    for (final op in plan.eventOps) {
      final uuid = op.row.uuid ?? newUuid();
      events[uuid] = applyUuid(
        uuid: uuid,
        prev: op.row.uuid == null ? null : local.events[op.row.uuid!],
        fileStamp: op.row.updatedAt,
        targetBabyId: op.targetBabyId,
        tombstone: op.outcome == RowOutcome.tombstone,
        fileDeletedAt: op.row.deletedAt,
      );
    }

    final measurements = <String, LocalUuidRow>{}..addAll(local.measurements);
    for (final op in plan.measurementOps) {
      final uuid = op.row.uuid ?? newUuid();
      measurements[uuid] = applyUuid(
        uuid: uuid,
        prev: op.row.uuid == null ? null : local.measurements[op.row.uuid!],
        fileStamp: op.row.updatedAt,
        targetBabyId: op.targetBabyId,
        tombstone: op.outcome == RowOutcome.tombstone,
        fileDeletedAt: op.row.deletedAt,
      );
    }

    final reminders = <String, LocalUuidRow>{}..addAll(local.customReminders);
    final fakeReminderIds = <int, int>{};
    for (final op in plan.reminderOps) {
      final uuid = op.row.uuid ?? newUuid();
      final row = applyUuid(
        uuid: uuid,
        prev: op.row.uuid == null ? null : local.customReminders[op.row.uuid!],
        fileStamp: op.row.updatedAt,
        targetBabyId: op.targetBabyId,
        tombstone: op.outcome == RowOutcome.tombstone,
        fileDeletedAt: op.row.deletedAt,
      );
      reminders[uuid] = row;
      if (op.row.uuid != null) {
        fakeReminderIds[op.row.id] = row.localId!;
      }
    }

    String satelliteItemId(String opItemId, String? finalItemId) {
      if (finalItemId != null) return finalItemId;
      final fileId = customReminderIdOf(opItemId);
      if (fileId == null) return opItemId;
      return 'custom_${fakeReminderIds[fileId]!}';
    }

    final settings = <String, LocalCompositeRow>{}
      ..addAll(local.reminderSettings);
    for (final op in plan.settingsOps) {
      final itemId = satelliteItemId(op.row.itemId, op.finalItemId);
      settings[LocalRows.compositeKey(op.targetBabyId, itemId)] =
          localComp(op.targetBabyId, itemId, op.row.updatedAt ?? mintStamp);
    }

    final dismissals = <String, LocalCompositeRow>{}
      ..addAll(local.reminderDismissals);
    for (final op in plan.dismissalOps) {
      final itemId = satelliteItemId(op.row.itemId, op.finalItemId);
      dismissals[LocalRows.compositeKey(op.targetBabyId, itemId)] =
          localComp(op.targetBabyId, itemId, op.row.updatedAt ?? mintStamp);
    }

    final completionUuids = <String>{}..addAll(local.completionUuids);
    final completionKeys = <String>{}..addAll(local.completionKeys);
    for (final op in plan.completionOps) {
      final uuid = op.row.uuid ?? newUuid();
      final itemId = satelliteItemId(op.row.itemId, op.finalItemId);
      completionUuids.add(uuid);
      completionKeys.add(
          LocalRows.completionKey(op.targetBabyId, itemId, op.row.completedAt));
    }

    final profiles = <String, LocalProfileRow>{}..addAll(local.profiles);
    for (final op in plan.profileInserts) {
      final id = op.targetId ?? op.row.id;
      profiles[id] = LocalProfileRow(
        id: id,
        name: op.row.name,
        birthDateEpochMs: op.row.birthDateEpochMs,
        updatedAt: op.row.updatedAt ?? mintStamp,
      );
    }
    for (final op in plan.profileUpdates) {
      profiles[op.targetLocalId] = LocalProfileRow(
        id: op.targetLocalId,
        name: op.row.name,
        birthDateEpochMs: op.row.birthDateEpochMs,
        updatedAt: op.row.updatedAt ?? mintStamp,
      );
    }

    return LocalRows(
      events: events,
      measurements: measurements,
      customReminders: reminders,
      completionUuids: completionUuids,
      completionKeys: completionKeys,
      reminderSettings: settings,
      reminderDismissals: dismissals,
      profiles: profiles,
    );
  }

  group('idempotency (second run writes nothing)', () {
    test('apply the plan, re-run computeMerge, expect zero writes', () {
      // The document is pure format-6: every uuid-bearing row carries a uuid
      // and a stamp. That is what makes a re-run a no-op — see the legacy
      // group below for the pre-6 degradation contract.
      final local = LocalRows(
        profiles: {
          'lB': localProfile('lB', stamp: 400),
          'lD': localProfile('lD', name: 'Other', birth: 0, stamp: 100),
        },
        events: {
          'u1': localEv('u1', stamp: 100, babyId: 'lB'),
          'u2': localEv('u2', stamp: 100, babyId: 'lB'),
          'u5': localEv('u5', stamp: 500, babyId: 'lB'),
          'u6': localEv('u6', stamp: 600, babyId: 'lB', deletedAt: 600),
          'u8': localEv('u8', stamp: 400, babyId: 'lB'),
        },
        measurements: {
          'mu1': localEv('mu1', stamp: 100, babyId: 'lB'),
        },
        customReminders: {
          'ru7': localEv('ru7', stamp: 400, babyId: '', localId: 42),
        },
        reminderSettings: {
          LocalRows.compositeKey('', 'custom_42'):
              localComp('', 'custom_42', 100),
        },
        reminderDismissals: {
          LocalRows.compositeKey('lB', 'vitaminD'):
              localComp('lB', 'vitaminD', 300),
        },
        completionKeys: {
          LocalRows.completionKey('lB', 'vitaminD', baseTime),
        },
      );
      final doc = file(
        profiles: [
          profile('fA', name: 'Alice', birth: 1000, active: true, stamp: 500),
          profile('fC', name: 'Cleo', birth: 2000, stamp: 300),
        ],
        events: [
          ev('u1', stamp: 200, babyId: 'fA'),
          ev('u2', stamp: 100, babyId: 'fA'),
          ev('u3', stamp: 300, babyId: 'fC'),
          ev('u5', stamp: 900, babyId: 'fA', deletedAt: 900),
          ev('u6', stamp: 700, babyId: 'fA'),
          ev('u7', stamp: 800, babyId: 'fA', deletedAt: 800),
          ev('u8', stamp: 400, babyId: 'fC'),
        ],
        measurements: [meas('mu1', stamp: 250, babyId: 'fA')],
        reminders: [
          remind(7, uuid: 'ru7', label: 'Vit', stamp: 450),
          remind(8, uuid: 'ru8', label: 'Bath', babyId: 'fC', stamp: 350),
        ],
        settings: [
          setting('vitaminD', babyId: 'fA', stamp: 220),
          setting('custom_7', stamp: 230),
          setting('custom_8', babyId: 'fC', stamp: 240),
          setting('custom_12', stamp: 260),
        ],
        dismissals: [dismissal('vitaminD', babyId: 'fA', stamp: 180)],
        completions: [
          completion('vitaminD', uuid: 'cu1', babyId: 'fA'),
          completion('vitaminD', uuid: 'cu1', babyId: 'fA'),
          completion('custom_7', uuid: 'cu2'),
          completion('vitaminD', at: baseTime, babyId: 'fA'),
          completion('vitaminD', at: DateTime.utc(2026, 1, 3), babyId: 'fA'),
        ],
        appSettings: const [ImportedAppSetting(key: 'k', value: 'v')],
      );

      // ── First run: the plan. ────────────────────────────────────────────
      final aliases = const {'fA': 'lB'};
      final plan =
          computeMerge(local: local, file: doc, profileAliases: aliases);

      // Profiles: fA mapped (edit), fC inserted.
      expect(plan.profileInserts.map((o) => o.row.id), ['fC']);
      expect(plan.profileUpdates.single.targetLocalId, 'lB');
      expect(plan.counters.profilesMapped, 1);

      // Events: u1 updated, u2 tie-duplicate, u3 insert, u5 tombstoned,
      // u6 restored, u7 skipped-tombstone, u8 tie-moved conflict.
      expect(plan.eventOps, hasLength(4));
      final byUuid = {for (final o in plan.eventOps) o.row.uuid: o.outcome};
      expect(byUuid['u1'], RowOutcome.update);
      expect(byUuid['u3'], RowOutcome.insert);
      expect(byUuid['u5'], RowOutcome.tombstone);
      expect(byUuid['u6'], RowOutcome.restore);
      expect(byUuid.containsKey('u7'), isFalse);
      expect(byUuid.containsKey('u2'), isFalse);
      expect(byUuid.containsKey('u8'), isFalse);
      expect(t(plan, MergeTable.trackingEvents).inserted, 1);
      expect(t(plan, MergeTable.trackingEvents).updated, 1);
      expect(t(plan, MergeTable.trackingEvents).restored, 1);
      expect(t(plan, MergeTable.trackingEvents).tombstoned, 1);
      expect(t(plan, MergeTable.trackingEvents).skippedDuplicates, 1);
      expect(t(plan, MergeTable.trackingEvents).skippedTombstones, 1);
      expect(t(plan, MergeTable.trackingEvents).conflictsLocalWins, 1);

      // Reminders: ru7 updated (shared stays shared), ru8 inserted.
      expect(plan.reminderOps, hasLength(2));
      expect(
          plan.reminderOps
              .where((o) => o.row.uuid == 'ru7')
              .single
              .targetBabyId,
          '');

      // D17 map: both file reminders, both uuid-bearing.
      expect(plan.customSatelliteUuids, {7: 'ru7', 8: 'ru8'});

      // Settings: vitaminD reparented insert; custom_7 re-keyed at plan level;
      // custom_8 keeps the file itemId (the transaction re-keys it); custom_12
      // skipped (its reminder is absent from the file).
      expect(plan.settingsOps.map((o) => o.row.itemId),
          ['vitaminD', 'custom_7', 'custom_8']);
      expect(plan.settingsOps[1].finalItemId, 'custom_42');
      expect(plan.settingsOps[2].finalItemId, isNull);
      expect(t(plan, MergeTable.reminderSettings).skippedSatellites, 1);

      // Dismissals: stale (local 300 > file 180) → duplicate.
      expect(plan.dismissalOps, isEmpty);
      expect(t(plan, MergeTable.reminderDismissals).skippedDuplicates, 1);

      // Journal: cu1 once, cu2 (re-keyed satellite), the legacy key-dup, and
      // the fresh legacy row.
      expect(plan.completionOps, hasLength(3));

      // ── Second run: the same document, the state the plan produced. ─────
      final after = applyPlan(local, plan);
      final again =
          computeMerge(local: after, file: doc, profileAliases: aliases);

      expect(again.isEmpty, isTrue, reason: 'a re-run must write nothing');
      for (final table in MergeTable.values) {
        expect(t(again, table).writes, 0, reason: 'no writes to $table');
      }
      // The mapped-and-now-local profiles all count as mapped: the file id
      // fC is a local id on the second pass.
      expect(again.counters.profilesMapped, 2);
    });
  });

  group('legacy documents (pre-6)', () {
    test('a uuid-less row has no identity: every run re-inserts it', () {
      // Format ≤ 5 rows carry no uuid, so the merge cannot tell them apart
      // across runs. Re-importing a legacy file duplicates its uuid-table
      // rows — the same degradation the current restore already has. The
      // journal is unaffected: its key identity survives.
      final doc = file(formatVersion: 5, events: [ev(null, id: 1, stamp: 0)]);
      final first = computeMerge(
        local: const LocalRows(),
        file: doc,
        profileAliases: const {},
      );
      expect(first.eventOps, hasLength(1));
      final after = applyPlan(const LocalRows(), first);
      final second =
          computeMerge(local: after, file: doc, profileAliases: const {});
      expect(second.eventOps, hasLength(1),
          reason: 'no identity, no dedup — documented, not a bug');
    });

    test('a legacy journal row dedupes on its key across runs', () {
      final doc = file(
          formatVersion: 5,
          completions: [completion('vitaminD', at: baseTime)]);
      final first = computeMerge(
        local: const LocalRows(),
        file: doc,
        profileAliases: const {},
      );
      final after = applyPlan(const LocalRows(), first);
      final second =
          computeMerge(local: after, file: doc, profileAliases: const {});
      expect(second.completionOps, isEmpty);
    });
  });

  // ── suggestLocalProfileId: the mapping step's one-tap pre-selection ───────

  group('suggestLocalProfileId', () {
    test('suggests the exact (name, birth date) match', () {
      expect(
        suggestLocalProfileId(
          profile('fA', name: 'Alice', birth: 1000),
          LocalRows(profiles: {
            'lB': localProfile('lB', name: 'Alice', birth: 1000),
            'lC': localProfile('lC', name: 'Bob', birth: 2000),
          }),
        ),
        'lB',
      );
    });

    test('suggests nothing when no local profile matches', () {
      expect(
        suggestLocalProfileId(
          profile('fA', name: 'Alice', birth: 1000),
          LocalRows(
              profiles: {'lB': localProfile('lB', name: 'Bob', birth: 2000)}),
        ),
        isNull,
      );
    });

    test('suggests nothing for twins (the parent must pick)', () {
      expect(
        suggestLocalProfileId(
          profile('fA', name: 'Twin', birth: 1000),
          LocalRows(profiles: {
            'l1': localProfile('l1', name: 'Twin', birth: 1000),
            'l2': localProfile('l2', name: 'Twin', birth: 1000),
          }),
        ),
        isNull,
      );
    });

    test('a missing birth date on either side never matches', () {
      expect(
        suggestLocalProfileId(
          profile('fA', name: 'Alice', birth: 1000),
          LocalRows(
              profiles: {'lB': localProfile('lB', name: 'Alice', birth: null)}),
        ),
        isNull,
      );
    });
  });

  // ── customReminderIdOf: the D17 key grammar ───────────────────────────────

  group('customReminderIdOf', () {
    test('preset items have no reminder id', () {
      expect(customReminderIdOf('vitaminD'), isNull);
      expect(customReminderIdOf(''), isNull);
    });

    test('a well-formed custom key decodes to its id', () {
      expect(customReminderIdOf('custom_7'), 7);
      expect(customReminderIdOf('custom_1234'), 1234);
    });

    test('a malformed custom key decodes to nothing (unmapped, D16)', () {
      expect(customReminderIdOf('custom_abc'), isNull);
      expect(customReminderIdOf('custom_'), isNull);
      expect(customReminderIdOf('custom_7x'), isNull);
    });
  });

  // ── MergeCounters: the screen's aggregate numbers ─────────────────────────

  group('counter aggregates', () {
    test('rowsInserted excludes the profiles, which get their own lines', () {
      final p = computeMerge(
        local: const LocalRows(),
        file: file(
          profiles: [
            profile('fA', stamp: 1),
            profile('fB', name: 'B', stamp: 2)
          ],
          events: [ev('u1', stamp: 3)],
        ),
        profileAliases: const {},
      );
      expect(p.counters.rowsInserted, 1);
      expect(p.counters.profilesImported, 2);
      expect(p.counters.hasChanges, isTrue);
    });
  });
}
