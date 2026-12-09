/// The staleness signal (Phase B.5, D-AT6): the one query the automatic-sync
/// gate runs before it decides a sync is worth arming, and the watch stream
/// that arms the debounce.
///
/// The watch assertion is the load-bearing one: a drift custom statement has
/// no inferred dependencies, so the reader declares them (`readsFrom`) — and
/// the write must go through drift's generated APIs, the way every repository
/// write does, or nothing notifies. If either half ever regresses, this test
/// goes red before a parent's feeding goes unsynced.
library;

import 'package:drift/drift.dart' hide Column, isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/data/local/app_db.dart';
import 'package:mamadera/features/sync/data/local_changes_reader.dart';

void main() {
  late AppDatabase database;
  late LocalChangesReader reader;

  setUp(() {
    database = AppDatabase(LazyDatabase(NativeDatabase.memory));
    addTearDown(database.close);
    reader = LocalChangesReader(Future.value(database));
  });

  /// One row in a syncable table, through drift's generated API — the same
  /// path every repository insert takes, and the only path the watch hears.
  Future<void> seedDismissal(int epochMs, {String itemId = 'item-1'}) =>
      database
          .into(database.reminderDismissals)
          .insert(
            ReminderDismissalsCompanion.insert(
              // baby_id omitted: the column carries DEFAULT '' (the shared
              // sentinel), and drift's generated insert types defaulted
              // columns as Value<T>.
              itemId: itemId,
              dismissedAt: DateTime.fromMillisecondsSinceEpoch(epochMs),
              updatedAt: epochMs,
            ),
          )
          .then((_) {});

  /// SQLite stores milliseconds; a `DateTime.now()` with microseconds never
  /// survives the round trip, so tests compare at the same precision.
  DateTime nowTruncated() => DateTime.fromMillisecondsSinceEpoch(
        DateTime.now().millisecondsSinceEpoch,
        isUtc: true,
      );

  test('an untouched database has no change to report', () async {
    expect(await reader.newestChangeUtc(), isNull);
  });

  test('a write to a syncable table is the newest change', () async {
    final stamp = nowTruncated();
    await seedDismissal(stamp.millisecondsSinceEpoch);

    expect(await reader.newestChangeUtc(), stamp);
  });

  test('the newest write wins over older ones', () async {
    final now = nowTruncated();
    await seedDismissal(
      now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
      itemId: 'item-old',
    );
    await seedDismissal(now.millisecondsSinceEpoch, itemId: 'item-new');

    expect(await reader.newestChangeUtc(), now);
  });

  test('a write outside the syncable set does not arm anything', () async {
    // app_settings is not in the dependency set: a notification-time change
    // is not a change a peer would merge, and the gate must not exchange for
    // it.
    await database
        .into(database.appSettings)
        .insert(
          AppSettingsCompanion.insert(
            key: 'notification_time_of_day',
            value: '07:30',
          ),
        )
        .then((_) {});

    expect(await reader.newestChangeUtc(), isNull);
  });

  test('the change stream emits after a committed write', () async {
    final emissions = <DateTime?>[];
    final subscription = reader.changes().listen(emissions.add);
    addTearDown(subscription.cancel);
    // The watch emits the current state first; let that land.
    await pumpEventQueue();
    final beforeWrite = emissions.length;

    final stamp = nowTruncated();
    await seedDismissal(stamp.millisecondsSinceEpoch);
    await pumpEventQueue();
    await pumpEventQueue();

    expect(emissions.length, greaterThan(beforeWrite));
    expect(emissions.last, stamp);
  });
}
