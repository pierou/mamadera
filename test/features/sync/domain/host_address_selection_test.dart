/// The D-4 address rule, pinned: RFC1918 only, preferred interfaces, picker on
/// ambiguity.
///
/// `NetworkInterface` is an abstract interface with no public constructor, so
/// the fixtures are fakes of it — the same types the selection reads in
/// production, with no network stack involved.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mamadera/features/sync/domain/host_address_selection.dart';

/// A [NetworkInterface] fixture: the two members the selection reads, with
/// anything else failing loudly through [Object.noSuchMethod].
class _FakeNetworkInterface implements NetworkInterface {
  _FakeNetworkInterface(this.name, this.addresses);

  @override
  final String name;

  @override
  final List<InternetAddress> addresses;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

NetworkInterface _interface(String name, List<String> addresses) =>
    _FakeNetworkInterface(
      name,
      addresses
          .map((address) =>
              InternetAddress(address, type: InternetAddressType.IPv4))
          .toList(),
    );

void main() {
  group('host address selection', () {
    test('RFC1918 addresses are kept, everything else is filtered out', () {
      final selection = HostAddressSelector.selectFrom(<NetworkInterface>[
        _interface('en0', <String>['192.168.1.10']),
        _interface('wwan0', <String>['8.8.8.8']), // public
        _interface('cell0', <String>['172.52.240.5']), // iOS cellular
        _interface('ll0', <String>['169.254.7.9']), // link-local
        _interface('lo0', <String>['127.0.0.1']), // loopback
        _interface('cg0', <String>['100.64.0.1']), // CGNAT
      ]);
      expect(selection, isA<SingleAddress>());
      final single = selection as SingleAddress;
      expect(single.candidate.address, '192.168.1.10');
      expect(single.candidate.interfaceName, 'en0');
    });

    test('the RFC1918 ranges are kept at their boundaries', () {
      // 10/8, 172.16/12 and 192.168/16 — including the edges, and excluding
      // the neighbours just outside them (172.15, 172.32, 192.169).
      for (final kept in <String>[
        '10.0.0.5',
        '172.16.0.5',
        '172.31.255.5',
        '192.168.0.5'
      ]) {
        expect(isRfc1918Address(InternetAddress(kept)), isTrue, reason: kept);
      }
      for (final refused in <String>[
        '172.15.0.5',
        '172.32.0.5',
        '192.169.0.5',
        '8.8.8.8'
      ]) {
        expect(isRfc1918Address(InternetAddress(refused)), isFalse,
            reason: refused);
      }
    });

    test('a preferred interface wins over the others', () {
      final selection = HostAddressSelector.selectFrom(<NetworkInterface>[
        _interface('en0', <String>['192.168.1.10']),
        _interface('wlan1', <String>['10.0.0.5']), // RFC1918 but not preferred
      ]);
      expect(selection, isA<SingleAddress>());
      expect((selection as SingleAddress).candidate.interfaceName, 'en0');
    });

    test('several preferred interfaces remain -> ambiguity, never a guess', () {
      final selection = HostAddressSelector.selectFrom(<NetworkInterface>[
        _interface('en0', <String>['192.168.1.10']),
        _interface('wlan0', <String>['192.168.1.11']),
      ]);
      expect(selection, isA<AmbiguousAddresses>());
      final candidates = (selection as AmbiguousAddresses).candidates;
      expect(candidates, hasLength(2));
    });

    test('the same address on two interfaces is one candidate', () {
      final selection = HostAddressSelector.selectFrom(<NetworkInterface>[
        _interface('en0', <String>['192.168.1.10']),
        _interface('wlan0', <String>['192.168.1.10']),
      ]);
      expect(selection, isA<SingleAddress>());
      expect((selection as SingleAddress).candidate.address, '192.168.1.10');
    });

    test('nothing usable -> NoAddress, never a fabricated one', () {
      final selection = HostAddressSelector.selectFrom(<NetworkInterface>[
        _interface('wwan0', <String>['8.8.8.8']),
        _interface('cell0', <String>['172.52.240.5']),
      ]);
      expect(selection, isA<NoAddress>());
    });

    test('select() asks for IPv4 interfaces without loopback or link-local',
        () async {
      ({
        InternetAddressType? type,
        bool? includeLoopback,
        bool? includeLinkLocal
      })? captured;
      final selector = HostAddressSelector(
        interfaceLister: ({
          InternetAddressType? type,
          bool? includeLoopback,
          bool? includeLinkLocal,
        }) async {
          captured = (
            type: type,
            includeLoopback: includeLoopback,
            includeLinkLocal: includeLinkLocal,
          );
          return <NetworkInterface>[
            _interface('en0', <String>['192.168.1.10'])
          ];
        },
      );
      expect(await selector.select(), isA<SingleAddress>());
      expect(
        captured,
        (
          type: InternetAddressType.IPv4,
          includeLoopback: false,
          includeLinkLocal: false,
        ),
      );
    });
  });
}
