/// The QR payload of QR pairing plan D-2, parsed before any network contact.
///
/// Format: `mamadera-sync://1/<hostIPv4>/<port>?t=<windowNonce>` — the version
/// segment, an IPv4 literal, a TCP port, and the host's per-window nonce.
/// Anything else is refused here, at parse time: a non-Mamadera or malformed
/// code never reaches a socket ("that is not a Mamadera code"), and the D-5
/// endpoint gate (IPv4 literal, RFC1918, port bounds, not this phone's own
/// address) runs before the joiner dials — the same gate [validateSyncEndpoint]
/// applies to a stored endpoint at dial time.
///
/// The parser never resolves anything: the host half is an IP literal or it is
/// refused, so a scanned QR cannot trigger DNS egress.
///
/// See also:
///   * `docs/PLAN-sync-qr-pairing.md` D-2 (QR payload + window nonce) and
///     D-5 (endpoint validation gate).
library;

import 'dart:io';

import 'host_address_selection.dart';
import 'model/sync_failure.dart';

/// The scheme prefix every Mamadera pairing QR carries.
const String qrSchemePrefix = 'mamadera-sync://';

/// The version segment. A different number is a format this build does not
/// speak: refused as [SyncFailureReason.unsupportedVersion], never parsed on.
const String qrVersionSegment = '1';

/// The ceiling for the window nonce, matching the hello wire field's bound
/// (`sync_wire_message.dart`).
const int qrNonceMaxLength = 64;

/// What a scanned QR carries: where to dial, and the window nonce that proves
/// the code is this window's (D-2).
class ScannedEndpoint {
  const ScannedEndpoint({
    required this.host,
    required this.port,
    required this.windowNonce,
  });

  /// IPv4 literal of the host's listener.
  final String host;

  /// The TCP port the host actually bound — stable or fallback (D-8).
  final int port;

  /// The host's per-window nonce, echoed back in the pairing-mode hello.
  /// Freshness proof, not content: [toString] stays address-only, so the
  /// nonce never reaches a log line this object lands in.
  final String windowNonce;

  @override
  String toString() => 'ScannedEndpoint($host:$port)';
}

/// Parses one QR payload, or throws a [SyncFailure] naming why.
///
/// Structural failures — foreign scheme, wrong shape, missing nonce, a port
/// that is not a number — carry [SyncFailureReason.malformedMessage]; a version
/// this build does not speak carries [SyncFailureReason.unsupportedVersion];
/// endpoint failures carry [SyncFailureReason.endpointRefused] (the D-5 gate,
/// run here so a refused endpoint never reaches a connect). The details stay
/// in the log; the reasons are what the screen translates.
ScannedEndpoint parseQrPayload(String payload) {
  final trimmed = payload.trim();
  if (!trimmed.startsWith(qrSchemePrefix)) {
    throw const SyncFailure(
      SyncFailureReason.malformedMessage,
      detail: 'qr: foreign or malformed scheme',
    );
  }
  final rest = trimmed.substring(qrSchemePrefix.length);
  final queryStart = rest.indexOf('?');
  final path = queryStart < 0 ? rest : rest.substring(0, queryStart);
  final query = queryStart < 0 ? '' : rest.substring(queryStart + 1);

  final segments = path.split('/');
  if (segments.length != 3) {
    throw const SyncFailure(
      SyncFailureReason.malformedMessage,
      detail: 'qr: expected version/host/port segments',
    );
  }
  if (segments[0] != qrVersionSegment) {
    throw SyncFailure(
      SyncFailureReason.unsupportedVersion,
      detail: 'qr: version ${segments[0]}',
    );
  }

  final port = int.tryParse(segments[2]);
  if (port == null) {
    throw const SyncFailure(
      SyncFailureReason.malformedMessage,
      detail: 'qr: port is not a number',
    );
  }

  // Unknown query parameters are ignored — the version segment is what gates
  // the format; `t` is the one parameter this version reads.
  final nonce = Uri.splitQueryString(query)['t'];
  if (nonce == null || nonce.isEmpty || nonce.length > qrNonceMaxLength) {
    throw const SyncFailure(
      SyncFailureReason.malformedMessage,
      detail: 'qr: window nonce missing or out of bounds',
    );
  }

  // The D-5 gate runs at parse time, before any network contact: an endpoint
  // that would be refused at dial time is refused here instead. The
  // own-address half of the gate belongs to the dial path, which knows this
  // phone's address — [validateSyncEndpoint] takes it there.
  validateSyncEndpoint(segments[1], port);
  return ScannedEndpoint(host: segments[1], port: port, windowNonce: nonce);
}

/// Builds the payload a pairing host's QR carries — the exact inverse of
/// [parseQrPayload], so host and joiner cannot drift apart: the host renders
/// what this returns, the joiner feeds the scanned string to the parser.
/// The nonce is the host's current window value (D-2); a photographed QR dies
/// at the host's hello gate, not here.
String encodeQrPayload({
  required String host,
  required int port,
  required String windowNonce,
}) {
  return '$qrSchemePrefix$qrVersionSegment/$host/$port?t=$windowNonce';
}

/// The D-5 endpoint gate: refuse before dialing, with a reason the screen can
/// translate.
///
/// IPv4 literal only (no DNS egress), RFC1918 only — so loopback, link-local,
/// CGNAT, public addresses and iOS cellular 172.52/21 are all out — port
/// 1–65535, and not this phone's own address. A refusal raises
/// [SyncFailureReason.endpointRefused]: the screen frames it as "not on the
/// same Wi-Fi network" and offers a re-scan, never "try again near the other
/// phone" — a stale IP is a re-pairing, not a retry.
void validateSyncEndpoint(String host, int port, {String? ownAddress}) {
  final address = InternetAddress.tryParse(host);
  if (address == null || address.type != InternetAddressType.IPv4) {
    throw const SyncFailure(
      SyncFailureReason.endpointRefused,
      detail: 'endpoint: host is not an IPv4 literal',
    );
  }
  if (address.isLoopback || address.isLinkLocal || !isRfc1918Address(address)) {
    throw const SyncFailure(
      SyncFailureReason.endpointRefused,
      detail: 'endpoint: host is not on a private LAN range',
    );
  }
  if (port < 1 || port > 65535) {
    throw const SyncFailure(
      SyncFailureReason.endpointRefused,
      detail: 'endpoint: port out of range',
    );
  }
  if (ownAddress != null) {
    final own = InternetAddress.tryParse(ownAddress);
    if (own != null && own.address == address.address) {
      throw const SyncFailure(
        SyncFailureReason.endpointRefused,
        detail: "endpoint: this phone's own address",
      );
    }
  }
}
