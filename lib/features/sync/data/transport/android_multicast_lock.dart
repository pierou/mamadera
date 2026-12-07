import 'dart:io';

import 'package:flutter/services.dart';

import 'beacon_discovery.dart';

/// Android's `WIFI_MULTICAST_LOCK`, taken for the length of one discovery window.
///
/// Android 6+ drops multicast and broadcast reception while the device is idle,
/// which silently breaks discovery on a phone that is merely lying there with its
/// screen off — the state a family's phones are actually in. The permission is
/// `CHANGE_WIFI_MULTICAST_STATE`, which is **not** a runtime permission: there is
/// no dialog for it, so this is a four-line platform channel rather than a
/// dependency on one of the `multicast_lock` plugins on pub.dev.
///
/// The lock is reference-counted by the OS and is released by us when the window
/// closes. Holding it is a battery cost, so it is held for as short a time as the
/// discovery protocol tolerates and never across a pairing or a transfer.
class AndroidMulticastLock implements MulticastLock {
  const AndroidMulticastLock();

  static const MethodChannel _channel =
      MethodChannel('mamadera/sync_multicast');

  @override
  Future<void> acquire() async {
    try {
      await _channel.invokeMethod<void>('acquire');
    } on PlatformException {
      // One branch is enough, because `MissingPluginException` — a host test, a
      // desktop run, an F-Droid build of a Flutter version with no Java side yet —
      // is a *subtype* of this one. Neither a locked-out radio nor an absent
      // plugin is worth a message: the honest signal to the parent is the sweep
      // finding nobody, which the screen already reports.
    }
  }

  @override
  Future<void> release() async {
    try {
      await _channel.invokeMethod<void>('release');
    } on PlatformException {
      // A release that cannot happen must not break a session: Android drops the
      // multicast lock when the app dies, so the worst case is a lock held until
      // the process ends. See [_channel] for why acquire swallows the same family.
    }
  }

  @override
  String toString() => 'MulticastLock(android)';
}

/// The lock this device needs: the real one on Android, nothing anywhere else.
///
/// Lives here rather than in [MulticastLock.none]'s file so `beacon_discovery.dart`
/// keeps no Flutter import: the discovery layer stays testable as pure Dart.
MulticastLock multicastLockForDevice() =>
    Platform.isAndroid ? const AndroidMulticastLock() : MulticastLock.none();
