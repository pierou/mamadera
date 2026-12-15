/// The ceilings, pinned to each other.
///
/// `SyncLimits` documents two relationships that nothing enforced until now:
/// the document ceiling **is** the file-path ceiling (`maxBackupBytes`), and
/// the frame ceiling is sized to hold a sealed maximum document. Two constants
/// that agree "by construction" drift the first time one of them is edited;
/// these two assertions are the construction.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/import/domain/repositories/import_repository.dart';
import 'package:mamadera/features/sync/domain/model/sync_limits.dart';

void main() {
  test('the sync document ceiling is the file-path ceiling', () {
    // A peer payload that skipped the backup limit would reach `parseExport`
    // through a door the share-sheet path closes. One constant, both doors.
    expect(SyncLimits.maxDocumentBytes, maxBackupBytes);
  });

  test('the frame ceiling fits a sealed maximum document', () {
    // The worst case on the wire: the document as base64 (4/3 of its size)
    // inside the JSON envelope, plus the AEAD nonce and tag and the length
    // prefix. If this ever fails, `maxFrameBytes` is too small for a legal
    // document — the transport would refuse its own payload.
    final sealedWorstCase = (SyncLimits.maxDocumentBytes * 4 / 3).ceil() + 64;

    expect(
      SyncLimits.maxFrameBytes,
      greaterThan(sealedWorstCase),
      reason: 'the frame ceiling must hold a sealed maximum document',
    );
  });

  test('the ceilings are the ones the consent story assumes', () {
    // 5 MiB of baby records is the house limit everywhere; the sync feature
    // did not get its own, larger, one.
    expect(SyncLimits.maxDocumentBytes, 5 * 1024 * 1024);
    expect(SyncLimits.pairingWindowMinutes, 3);
    expect(SyncLimits.maxPairingAttemptsPerMinute, 8);
  });

  test('the protocol ports are the ones the QR pairing plan names', () {
    // 42891 is the beacon; 42892 is the stable sync listener (D-8). Both are
    // unprivileged and unusual — neither is port 5353 (this feature does not
    // speak DNS-SD), and the listener falls back to ephemeral when 42892 is
    // taken, so neither number is load-bearing beyond the plan's own copy.
    expect(SyncLimits.beaconPort, 42891);
    expect(SyncLimits.syncPort, 42892);
    expect(SyncLimits.syncPort, isNot(SyncLimits.beaconPort));
    expect(SyncLimits.syncPort, greaterThan(1024));
    expect(SyncLimits.syncPort, lessThan(65536));
  });
}
