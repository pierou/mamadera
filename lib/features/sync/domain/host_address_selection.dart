/// Which local address a pairing QR should carry (QR pairing plan D-4).
///
/// `NetworkInterface.list`, no route table (`network_info_plus` rejected,
/// D-B6). The rule: **IPv4 only, keep only RFC1918** (10/8, 172.16/12,
/// 192.168/16) — that one filter is what excludes loopback (127/8), link-local
/// (169.254/16) and iOS cellular (172.52.240/21, outside 172.16/12), every one
/// of which would be a QR the other phone can never reach. Interfaces named
/// `en0`/`wlan0`/`eth0` are preferred; several candidates remaining means a
/// picker, never a guess — and copy never says "Wi-Fi" unless proven.
///
/// Pure Dart: the selection is a function over an enumerated interface list,
/// so tests hand it `NetworkInterface` fixtures without a network stack.
/// [isRfc1918Address] is the shared half of that rule — the QR payload gate
/// (`qr_payload.dart`) validates scanned endpoints with the same predicate.
///
/// See also:
///   * `docs/PLAN-sync-qr-pairing.md` D-4 (host address selection).
library;

import 'dart:io';

/// One interface's usable IPv4 address, as the picker would list it.
class CandidateAddress {
  const CandidateAddress({required this.interfaceName, required this.address});

  /// The interface the address came from ("en0", "wlan0", "eth0", …).
  final String interfaceName;

  /// IPv4 literal, as `NetworkInterface` reported it.
  final String address;

  @override
  String toString() => 'CandidateAddress($interfaceName: $address)';
}

/// What the address selection decided.
sealed class HostAddressSelection {
  const HostAddressSelection();
}

/// Exactly one usable address: the QR encodes it, no picker.
final class SingleAddress extends HostAddressSelection {
  const SingleAddress({required this.candidate});

  final CandidateAddress candidate;
}

/// Several usable addresses remain: the screen shows a picker (or several QRs)
/// rather than guessing which one the other phone can reach (D-4).
final class AmbiguousAddresses extends HostAddressSelection {
  const AmbiguousAddresses({required this.candidates});

  final List<CandidateAddress> candidates;
}

/// Nothing usable — a cellular-only phone, or no interface at all. The screen
/// says so; it never claims a network the phone does not have.
final class NoAddress extends HostAddressSelection {
  const NoAddress();
}

/// The interfaces preferred for a pairing QR, in order (D-4).
const List<String> preferredInterfaceNames = <String>['en0', 'wlan0', 'eth0'];

/// Same shape as `NetworkInterface.list`, for injection in tests.
typedef HostInterfaceLister = Future<List<NetworkInterface>> Function({
  InternetAddressType type,
  bool includeLoopback,
  bool includeLinkLocal,
});

/// Selects the address(es) a pairing QR should carry.
class HostAddressSelector {
  HostAddressSelector({HostInterfaceLister? interfaceLister})
      : _listInterfaces = interfaceLister ?? NetworkInterface.list;

  final HostInterfaceLister _listInterfaces;

  /// Enumerates the IPv4 interfaces and selects.
  Future<HostAddressSelection> select() => _listInterfaces(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      ).then(selectFrom);

  /// The pure core: filter to RFC1918 IPv4, prefer the named interfaces, and
  /// signal ambiguity. Testable without a network stack.
  static HostAddressSelection selectFrom(List<NetworkInterface> interfaces) {
    final candidates = <CandidateAddress>[];
    for (final interface in interfaces) {
      for (final address in interface.addresses) {
        if (address.type != InternetAddressType.IPv4) continue;
        if (address.isLoopback || address.isLinkLocal) continue;
        if (!isRfc1918Address(address)) continue;
        candidates.add(CandidateAddress(
          interfaceName: interface.name,
          address: address.address,
        ));
      }
    }

    // The same LAN address can appear on two interfaces; keep one candidate
    // per address so the picker never lists the same IP twice.
    final byAddress = <String, CandidateAddress>{};
    for (final candidate in candidates) {
      byAddress.putIfAbsent(candidate.address, () => candidate);
    }
    final usable = byAddress.values.toList();
    if (usable.isEmpty) return const NoAddress();

    final preferred = usable
        .where((candidate) =>
            preferredInterfaceNames.contains(candidate.interfaceName))
        .toList();
    final pool = preferred.isEmpty ? usable : preferred;
    if (pool.length == 1) return SingleAddress(candidate: pool.single);
    return AmbiguousAddresses(candidates: pool);
  }
}

/// RFC1918 membership (10/8, 172.16/12, 192.168/16) — the only addresses a
/// pairing QR can carry on a home LAN.
///
/// This is what excludes loopback, link-local, CGNAT (100.64/10), public
/// addresses, and iOS cellular (172.52/21 is outside 172.16/12). The octets
/// are canonical because the caller has already parsed the address.
bool isRfc1918Address(InternetAddress address) {
  final octets = address.address.split('.');
  if (octets.length != 4) return false;
  final first = int.tryParse(octets[0]);
  final second = int.tryParse(octets[1]);
  if (first == null || second == null) return false;
  if (first == 10) return true;
  if (first == 172 && second >= 16 && second <= 31) return true;
  return first == 192 && second == 168;
}
