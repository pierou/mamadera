/// A device the beacon sweep found, before any trust exists.
///
/// Deliberately thin: the discovery beacon carries an **ephemeral token, not the
/// device id and not the label**, so what leaks to the local network is "a
/// Mamadera device is looking for a peer right now", which is the leak D-B1
/// accepted, and nothing that can be used to follow a phone around. Identity
/// arrives later, inside the authenticated handshake.
class DiscoveredPeer {
  const DiscoveredPeer({
    required this.token,
    required this.host,
    required this.port,
    required this.seenAtUtc,
  });

  /// Random per-window token. It changes every time the other device opens its
  /// pairing window, which is what stops the beacon becoming a tracking beacon.
  final String token;

  /// Where the beacon came from, as the socket saw it.
  final String host;

  /// The TCP port the peer's listener happens to be on. Ephemeral: only the
  /// beacon's UDP port is fixed.
  final int port;

  /// When the last beacon arrived. The browser drops entries older than three
  /// beacon intervals, so a device that stopped advertising disappears.
  final DateTime seenAtUtc;

  /// What the screen lists this as, before the handshake has a name for it.
  String get placeholderLabel =>
      'Mamadera ····${token.length >= 4 ? token.substring(token.length - 4) : token}';

  /// No label, no key: the token is not secret but it is still not printed next
  /// to peer content, so this stays a one-line description.
  @override
  String toString() => 'DiscoveredPeer($host:$port, $token)';
}
