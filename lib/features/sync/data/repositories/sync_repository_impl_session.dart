part of 'sync_repository_impl.dart';

/// One session: hello, keys, confirmation, documents, goodbye.
///
/// The same state machine runs in four corners of the matrix (pairing/sync ×
/// host/joiner) because the protocol is symmetric: the transcript is canonical
/// (both sides sort it), the record keys are derived per direction from both
/// device ids, and no step depends on who dialled. **What differs is the input
/// key material**: a pairing derives from the ephemeral ECDH secret alone and
/// must be verified by a human; a sync folds the stored pairing key into the
/// same derivation and is verified by the MAC alone. That is the whole of
/// D-B1 + D-B3 in one `if`.
class _SocketSyncSession implements SyncSession {
  // Public named parameters assigned to private fields: the language version of
  // this app predates private named parameters, and the fields are private
  // because a session's inputs are not something a caller should re-read.
  _SocketSyncSession({
    required LocalDeviceIdentity identity,
    required _SessionMode mode,
    required bool host,
    required Future<SyncPipe> pipeFuture,
    required SyncListener? listener,
    required BeaconStopper? discoveryStop,
    required PeerPairing? pairing,
    required DocumentBuilder? buildDocument,
    required PairingRepository pairings,
    required Random random,
    required PairingThrottle pairingThrottle,
    String? windowNonce,
    List<String> hostAddresses = const <String>[],
    SyncEndpoint? dialEndpoint,
  })  : _identity = identity,
        _mode = mode,
        _host = host,
        _pipeFuture = pipeFuture,
        _listener = listener,
        _discoveryStop = discoveryStop,
        _pairing = pairing,
        _buildDocument = buildDocument,
        _pairings = pairings,
        _random = random,
        _pairingThrottle = pairingThrottle,
        _windowNonce = windowNonce,
        _hostAddresses = hostAddresses,
        _dialEndpoint = dialEndpoint;

  final LocalDeviceIdentity _identity;
  final _SessionMode _mode;
  final bool _host;
  final Future<SyncPipe> _pipeFuture;
  final SyncListener? _listener;
  final BeaconStopper? _discoveryStop;
  final PeerPairing? _pairing;
  final DocumentBuilder? _buildDocument;
  final PairingRepository _pairings;
  final Random _random;

  /// The device-wide rolling minute of pairing attempts. Consulted before a
  /// code is put in front of the parent, so a flood cannot turn the comparison
  /// into an endurance test.
  final PairingThrottle _pairingThrottle;

  /// The pairing window's nonce (D-2): the host's own current-window value, or
  /// the joiner's scanned QR value. Null in sync mode and on the joiner side of
  /// a legacy pairing, where there is no QR to scan.
  final String? _windowNonce;

  /// The candidate addresses the host QR carries (D-4); empty off the host
  /// pairing side.
  final List<String> _hostAddresses;

  /// The endpoint this joiner dialled (D-8), so the stored pairing can carry the
  /// peer's address. Null on the host side and in sync mode.
  final SyncEndpoint? _dialEndpoint;

  final StreamController<SyncSessionEvent> _events =
      StreamController<SyncSessionEvent>();
  final Completer<bool> _codeDecision = Completer<bool>();

  /// The peer's `reject`, if one arrived while the parent was still looking at
  /// the code. See [_awaitCodeDecision].
  final Completer<RejectionCode> _peerReject = Completer<RejectionCode>();

  SyncPipe? _pipe;
  SyncKeySet? _keys;

  /// The peer's own name for itself: from the cleartext hello, then replaced by
  /// the encrypted meta. A pairing stores the second one, because the first is
  /// what an unverified device chose to claim.
  String? _peerLabel;
  RecordSealer? _sealer;
  RecordOpener? _opener;
  Timer? _windowTimer;
  bool _active = true;

  /// Frame payloads received but not yet consumed by the state machine, with
  /// the classification fixed **at arrival**: a frame is cleartext while the
  /// handshake has not passed the confirm exchange, sealed after it.
  ///
  /// Classifying at pop time would be wrong — the opener does not exist yet for
  /// the frames buffered before it — and classifying by "is the opener set?" at
  /// arrival would be wrong too when one TCP read carries the last cleartext
  /// frame and the first sealed one together, because the opener is only set
  /// after the cleartext frame has been *processed*. The protocol settles it
  /// deterministically: the peer's frames arrive in a fixed order — commit,
  /// hello, confirm, then everything sealed — so arrival index, not current
  /// state, says which kind a frame is.
  final List<_PendingFrame> _pendingBodies = <_PendingFrame>[];

  /// How many frames have arrived, used to classify each one.
  int _arrivalCount = 0;

  /// A failure that arrived while nothing was waiting. [_wake] used to drop it
  /// on the floor, which made the same injected frame fatal one moment and
  /// invisible the next; a failure is sticky until the session ends.
  SyncFailure? _stickyFailure;
  Completer<_PendingFrame>? _frameWaiter;
  Timer? _frameWatchdog;
  StreamSubscription<Uint8List>? _inboundSubscription;

  @override
  Stream<SyncSessionEvent> get events => _events.stream;

  @override
  bool get isActive => _active;

  /// Starts the exchange. Never throws: every failure becomes a
  /// [SessionFailed] event, because a session with a dead `Future` and no event
  /// is how a spinner lives forever on screen.
  void start() {
    unawaited(_run());
    // The window closes by itself. Without this a host-side session would sit
    // on an open port for as long as the screen stayed open, which is a
    // listener — and a listener is exactly what the mandate excludes.
    final window = _mode == _SessionMode.pairing
        ? const Duration(minutes: SyncLimits.pairingWindowMinutes)
        : SyncLimits.syncWindow;
    _windowTimer = Timer(window, () {
      unawaited(_fail(
        const SyncFailure(SyncFailureReason.pairingExpired),
      ));
    });
  }

  @override
  Future<void> confirmCode() async {
    if (!_codeDecision.isCompleted) _codeDecision.complete(true);
  }

  @override
  Future<void> declineCode() async {
    if (!_codeDecision.isCompleted) _codeDecision.complete(false);
  }

  @override
  Future<void> abort() => _close();

  // ── The state machine ────────────────────────────────────────────────

  Future<void> _run() async {
    try {
      _emit(SessionStarted(host: _host));
      if (_host) _emit(const SessionWaitingForPeer());
      final listening = _listeningEvent();
      if (listening != null) _emit(listening);

      _pipe = await _pipeFuture;
      _startReading(_pipe!);

      final keys = await _handshake();
      _keys = keys;

      await _exchangeMeta();
      final SyncSessionOutcome outcome;
      if (_mode == _SessionMode.pairing) {
        await _storePairing(keys);
        outcome = SyncSessionOutcome.paired;
      } else {
        outcome = await _exchangeDocuments();
      }
      await _send(const DoneMessage());
      _emit(SessionFinished(outcome: outcome));
      await _close();
    } on SyncFailure catch (failure) {
      await _fail(failure);
    } on Object catch (error, stackTrace) {
      _logger.e('sync session crashed', error: error, stackTrace: stackTrace);
      await _fail(
        const SyncFailure(
          SyncFailureReason.transportFailed,
          detail: 'unexpected',
        ),
      );
    } finally {
      await _dispose();
    }
  }

  /// The host's QR-window announcement (D-3), or null on every side that is not
  /// a pairing host: the nonce is pairing-mode-only and the listener exists on
  /// the host side only.
  SessionListening? _listeningEvent() {
    final nonce = _windowNonce;
    final listener = _listener;
    if (_mode != _SessionMode.pairing ||
        !_host ||
        nonce == null ||
        listener == null) {
      return null;
    }
    return SessionListening(
      nonce: nonce,
      port: listener.port,
      addresses: _hostAddresses,
      expiresAtUtc: DateTime.now().toUtc().add(
        const Duration(minutes: SyncLimits.pairingWindowMinutes),
      ),
    );
  }

  /// The parent's answer, or `false` the moment the peer rejects.
  ///
  /// A decision that waits only on the parent is a hang wearing a spinner: the
  /// other phone, which saw a different code and answered honestly, is already
  /// gone, and its `reject` landed in [_pendingBodies] where nobody was reading.
  /// It ends this wait instead.
  Future<bool> _awaitCodeDecision() {
    if (_codeDecision.isCompleted) return _codeDecision.future;
    return Future.any<bool>(<Future<bool>>[
      _codeDecision.future,
      _peerReject.future.then((_) => false),
    ]);
  }

  /// Hello, transcript, ECDH, code, MAC. See the class comment for the split.
  Future<SyncKeySet> _handshake() async {
    final myKeyPair = generateEphemeralKeyPair();
    final myNonce = _bytes(16);

    // Commitment first, hello second, both directions. See [helloCommitment]: this
    // ordering is the difference between a code the parents verify and a code an
    // on-path attacker can search for at its leisure.
    await _send(
      CommitMessage(
        commitmentBase64: base64Encode(
          helloCommitment(
            deviceId: _identity.deviceId,
            nonce: myNonce,
            publicKey: myKeyPair.publicKey,
          ),
        ),
      ),
    );

    final commitment = await _receive();
    if (commitment is! CommitMessage) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'expected commitment',
      );
    }

    await _send(HelloMessage(
      peerProtocolVersion: SyncWireMessage.protocolVersion,
      deviceId: _identity.deviceId,
      label: _identity.label,
      nonceBase64: base64Encode(myNonce),
      publicKeyBase64: base64Encode(myKeyPair.publicKey),
      appVersion: AppConfig.version,
      buildNumber: AppConfig.buildNumber,
      // The window nonce rides the hello (D-2): a joiner echoes the QR's value,
      // a host sends its own current-window value, and a re-sync sends null.
      windowNonce: _windowNonce,
    ));

    final revealed = await _receive();
    final hello = await _verifyPeerHello(this, revealed,
        committedBase64: commitment.commitmentBase64);

    final Uint8List ecdhSecret;
    try {
      ecdhSecret = ephemeralSharedSecret(
        mine: myKeyPair,
        peerPublicKey: base64Decode(hello.publicKeyBase64),
      );
    } on SyncFailure {
      await _sendSafely(
        const RejectionMessage(reason: RejectionCode.unspecified),
      );
      rethrow;
    }

    final transcript = SessionTranscript(
      myDeviceId: _identity.deviceId,
      myNonce: myNonce,
      myEphemeralPublicKey: myKeyPair.publicKey,
      peerDeviceId: hello.deviceId,
      peerNonce: base64Decode(hello.nonceBase64),
      peerEphemeralPublicKey: base64Decode(hello.publicKeyBase64),
    );

    // The only difference between pairing and sync: the stored key joins the
    // input material, which is what turns the MAC into an authentication.
    final ikm = _sessionIkm(ecdhSecret);
    final keys = SyncKeySet.derive(ikm: ikm, transcript: transcript);
    // The two inputs are spent: the derived keys carry everything this session
    // needs, and these buffers are the only place the secret material sits in
    // plain bytes. `BigInt` scalars inside pointycastle cannot be zeroed, which
    // is why `EphemeralKeyPair.destroy` drops references instead of claiming
    // erasure — the same honesty, one layer down.
    ecdhSecret.fillRange(0, ecdhSecret.length, 0);
    if (!identical(ikm, ecdhSecret)) {
      ikm.fillRange(0, ikm.length, 0);
    }

    if (_mode == _SessionMode.pairing) {
      // The one place a stranger can make this phone look: a code prompt is an
      // invitation to compare. Refuse to extend the invitation past the rolling
      // minute, and tell the peer why in its own protocol.
      if (!_pairingThrottle.tryAcquire()) {
        await _sendSafely(
          const RejectionMessage(reason: RejectionCode.rateLimited),
        );
        throw const SyncFailure(SyncFailureReason.rateLimited);
      }
      _emit(SessionNeedsCodeConfirmation(
        shortCode: keys.shortCode,
        peerLabel: hello.label,
      ));
      if (!await _awaitCodeDecision()) {
        final peerReason = _peerReject.isCompleted ? _peerReject.future : null;
        if (peerReason == null) {
          await _sendSafely(
            const RejectionMessage(reason: RejectionCode.codeDeclined),
          );
          throw const SyncFailure(SyncFailureReason.codeDeclined);
        }
        // The other phone looked at a different code and said so. Its stated
        // reason travels, so the screen here can name the real problem instead
        // of telling this parent to check a code they already checked.
        final rejection = await peerReason;
        throw SyncFailure(
          SyncFailureReason.peerRejected,
          detail: rejection.wireName,
        );
      }
    } else if (_pairing!.deviceId != hello.deviceId) {
      // A sync only ever runs with the device it was started for. Anything else
      // on the line is a different phone, and its MAC would not verify anyway —
      // checked here so the reason the parent sees is the true one.
      await _sendSafely(
        const RejectionMessage(reason: RejectionCode.unknownDevice),
      );
      throw const SyncFailure(SyncFailureReason.peerRejected,
          detail: 'peer id');
    }

    await _send(ConfirmMessage(macBase64: base64Encode(keys.confirmMac())));
    final confirm = await _receive();
    if (confirm is! ConfirmMessage ||
        !keys.verifyPeerMac(base64Decode(confirm.macBase64))) {
      await _sendSafely(
          const RejectionMessage(reason: RejectionCode.unspecified));
      throw const SyncFailure(SyncFailureReason.authenticationFailed);
    }

    _sealer = RecordSealer(
      key: keys.recordOut.key,
      noncePrefix: keys.recordOut.noncePrefix,
    );
    _opener = RecordOpener(
      key: keys.recordIn.key,
      noncePrefix: keys.recordIn.noncePrefix,
    );
    return keys;
  }

  /// Did the peer reveal the hello it committed to?
  ///
  /// Compared over the bytes, not the base64: two encodings of the same digest must
  /// match, and a peer that re-encodes with padding differences is not an attacker.
  /// A constant-time loop because a mismatch here is a security event, and this is
  /// the one comparison an on-path attacker gets to watch the timing of.
  bool _commitmentMatches(String committedBase64, HelloMessage hello) {
    final Uint8List committed;
    final Uint8List nonce;
    final Uint8List publicKey;
    try {
      committed = base64Decode(committedBase64);
      nonce = base64Decode(hello.nonceBase64);
      publicKey = base64Decode(hello.publicKeyBase64);
    } on FormatException {
      return false;
    }
    if (committed.length != 32) return false;

    final computed = helloCommitment(
      deviceId: hello.deviceId,
      nonce: nonce,
      publicKey: publicKey,
    );
    var difference = 0;
    for (var i = 0; i < committed.length; i++) {
      difference |= committed[i] ^ computed[i];
    }
    return difference == 0;
  }

  /// Input key material: the ephemeral secret, plus the stored pairing key when
  /// there is one.
  ///
  /// Concatenation, not XOR and not an HMAC of the two: HKDF's extract step
  /// already models "one of these inputs may be attacker-chosen", which is the
  /// property wanted here — an attacker who can choose an ephemeral key cannot
  /// choose the resulting key without the stored secret.
  Uint8List _sessionIkm(Uint8List ecdhSecret) {
    final pairing = _pairing;
    if (pairing == null) return ecdhSecret;

    // Fail **closed**. A sync session that could not read its pairing key and
    // carried on with the ephemeral secret alone would be an unauthenticated
    // exchange that still looked like a sync — the one degradation this protocol
    // must not offer. `PeerPairing.fromMap` already refuses an empty key, so this
    // is a guard against a future store, not a live bug; a short key, though, is
    // just a key that decodes.
    final stored = pairing.syncKeyBytes;
    if (stored.length < 32) {
      throw const SyncFailure(
        SyncFailureReason.authenticationFailed,
        detail: 'pairing key unusable',
      );
    }
    return Uint8List.fromList(<int>[...ecdhSecret, ...stored]);
  }

  Future<void> _exchangeMeta() async {
    await _send(MetaMessage(
      deviceId: _identity.deviceId,
      label: _identity.label,
    ));
    final meta = await _receive();
    if (meta is MetaMessage) _peerLabel = meta.label;
    if (meta is! MetaMessage) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'expected meta',
      );
    }
  }

  Future<void> _storePairing(SyncKeySet keys) async {
    final stored = PeerPairing(
      deviceId: keys.peerDeviceId,
      label: (_peerLabel == null || _peerLabel!.isEmpty)
          ? _unknownLabel
          : _peerLabel!,
      syncKeyBase64: base64Encode(keys.pairingKey),
      pairedAtUtc: DateTime.now().toUtc(),
      endpoint: _peerEndpoint(),
    );
    await _pairings.savePairing(stored);
    _logger.d('sync: paired with a device');
    _emit(SessionPaired(pairing: stored));
  }

  /// Where the peer listens, as this side learned it (D-8).
  ///
  /// The host learns the joiner's address locally from the accepted socket's
  /// remote address — never from anything the peer claims on the wire, so no
  /// wire field carries it — and pairs it with the stable sync port, where the
  /// joiner listens when it hosts the next session. The joiner keeps the
  /// endpoint it dialled, but only when that was the stable port: an ephemeral
  /// port is meaningless next session, so a fallback-port pairing keeps no
  /// endpoint and re-syncs through the legacy sweep instead (plan §2.1).
  PeerEndpoint? _peerEndpoint() {
    if (_host) {
      final remoteHost = _pipe?.remoteHost;
      if (remoteHost == null) return null;
      return PeerEndpoint(host: remoteHost, port: SyncLimits.syncPort);
    }
    final dialled = _dialEndpoint;
    if (dialled == null || dialled.port != SyncLimits.syncPort) return null;
    return PeerEndpoint(host: dialled.host, port: dialled.port);
  }

  /// The document exchange, both directions, in the same order on both sides.
  ///
  /// `buildDocument` runs here and nowhere earlier: the peer has verified the
  /// pairing MAC by this point, so the read of the database is caused by a
  /// device that already proved it holds the key.
  Future<SyncSessionOutcome> _exchangeDocuments() async {
    final build = _buildDocument;
    if (build == null) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'no document builder',
      );
    }

    final document = await build();
    final documentBytes = utf8.encode(document).length;
    final digest =
        base64Encode(crypto.sha256.convert(utf8.encode(document)).bytes);
    await _send(SyncOfferMessage(
      documentBytes: documentBytes,
      digestBase64: digest,
    ));
    _emit(SessionSendingDocument(bytes: documentBytes));

    await _send(SyncDocumentMessage(
      envelopeJson: SyncEnvelope.seal(
        document: document,
        key: _keys!.documentOutKey,
        senderDeviceId: _identity.deviceId,
        nonce: _bytes(12),
      ).encode(),
    ));

    final offer = await _receive();
    if (offer is! SyncOfferMessage) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'expected sync offer',
      );
    }
    if (offer.documentBytes > SyncLimits.maxDocumentBytes) {
      throw const SyncFailure(
        SyncFailureReason.payloadTooLarge,
        detail: 'declared',
      );
    }

    final incoming = await _receive();
    if (incoming is! SyncDocumentMessage) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'expected document',
      );
    }

    final envelope = SyncEnvelope.open(
      envelopeJson: incoming.envelopeJson,
      key: _keys!.documentInKey,
      expectedSenderDeviceId: _pairing!.deviceId,
    );
    _emit(SessionReceivingDocument(
      bytes: utf8.encode(envelope.document).length,
    ));
    _emit(SessionPeerDocument(
      documentJson: envelope.document,
      sentAtUtc: envelope.sentAt,
      digestBase64: offer.digestBase64,
    ));
    return SyncSessionOutcome.documentDelivered;
  }

  // ── Frames ───────────────────────────────────────────────────────────

  void _startReading(SyncPipe pipe) {
    _inboundSubscription = pipe.inbound.listen(
      _onChunk,
      onError: (Object error) {
        _wake(
          SyncFailure(
            SyncFailureReason.transportFailed,
            detail: 'read ${error.runtimeType}',
          ),
        );
      },
      onDone: () => _wake(
        const SyncFailure(
          SyncFailureReason.transportFailed,
          detail: 'peer closed',
        ),
      ),
      cancelOnError: false,
    );
  }

  final FrameAssembler _assembler = FrameAssembler();

  void _onChunk(Uint8List chunk) {
    final List<Uint8List> bodies;
    try {
      bodies = _assembler.add(chunk);
    } on SyncFailure catch (failure) {
      _wake(failure);
      return;
    }
    for (final body in bodies) {
      _arrivalCount++;
      final sealed = _arrivalCount > _preConfirmFrames;
      _pendingBodies.add(_PendingFrame(body: body, sealed: sealed));
      // Only cleartext frames can carry a rejection: after the confirm exchange
      // there is no such thing as an unauthenticated "no" any more.
      if (!sealed) _noticeRejection(body);
      // The queue is bounded because, before the confirm exchange, its producer
      // has proved nothing: a stranger must not be able to grow this phone's
      // memory while the parent reads a code. A real session never exceeds a
      // handful.
      if (_pendingBodies.length > _maxPendingFrames) {
        _wake(const SyncFailure(
          SyncFailureReason.payloadTooLarge,
          detail: 'too many buffered frames',
        ));
        return;
      }
    }
    _wake(null);
  }

  /// The next message, waiting for one if nothing is buffered.
  ///
  /// Pre-confirmation frames are the cleartext ones the handshake needs in
  /// order to exist; from the record layer onwards every frame has been opened
  /// by [RecordOpener] before it reaches [_pendingBodies] (see [_onChunk]). A
  /// peer's `reject` is turned into a failure here rather than returned as a
  /// message the caller would then have to remember to check for.
  Future<SyncWireMessage> _receive() async {
    final sticky = _stickyFailure;
    if (sticky != null) throw sticky;
    if (_pendingBodies.isNotEmpty) return _decode(_pendingBodies.removeAt(0));

    final waiter = Completer<_PendingFrame>();
    _frameWaiter = waiter;
    // An explicit Timer, not `Future.timeout`: the timer a timeout installs is
    // not reachable, so a session the parent walked away from would keep
    // counting its 45 seconds after the socket was already closed.
    final watchdog = Timer(SyncLimits.frameTimeout, () {
      if (!waiter.isCompleted) {
        waiter.completeError(
          const SyncFailure(
            SyncFailureReason.transportFailed,
            detail: 'frame timeout',
          ),
        );
      }
    });
    _frameWatchdog = watchdog;
    try {
      return _decode(await waiter.future);
    } finally {
      watchdog.cancel();
      _frameWatchdog = null;
      _frameWaiter = null;
    }
  }

  /// Records a peer rejection that landed while the code decision was open.
  ///
  /// A parse attempt, not a second state machine: pre-confirmation frames are
  /// cleartext by necessity (there is no key yet), so this costs a `jsonDecode`
  /// of a frame that was going to be decoded anyway.
  void _noticeRejection(Uint8List body) {
    if (_peerReject.isCompleted) return;
    try {
      final message = SyncWireMessage.decode(utf8.decode(body));
      if (message is RejectionMessage && !_peerReject.isCompleted) {
        _peerReject.complete(message.reason);
      }
    } on Object {
      // Not a message we can read: whatever it is, `_decode` will say so when
      // the state machine gets to it. A rejection peek never decides anything.
    }
  }

  SyncWireMessage _decode(_PendingFrame frame) {
    final Uint8List plaintext;
    if (frame.sealed) {
      final opener = _opener;
      if (opener == null) {
        // Unreachable in a correct session: a sealed frame is only buffered
        // after the opener exists, and it is only opened after that frame's
        // predecessors have been processed.
        throw const SyncFailure(
          SyncFailureReason.malformedMessage,
          detail: 'sealed frame before the record layer',
        );
      }
      plaintext = opener.open(frame.body);
    } else {
      plaintext = frame.body;
    }
    final message = SyncWireMessage.decode(utf8.decode(plaintext));
    if (message is RejectionMessage) {
      throw SyncFailure(
        SyncFailureReason.peerRejected,
        detail: message.reason.wireName,
      );
    }
    return message;
  }

  /// Wakes a waiting [_receive], either with the next buffered frame or with the
  /// reason there will not be one. A failure that arrives with nobody waiting is
  /// **kept**, not dropped: the next [_receive] throws it, so a frame injected
  /// between two reads is as fatal as one injected during a read.
  void _wake(SyncFailure? failure) {
    if (failure != null) {
      _stickyFailure ??= failure;
      final waiter = _frameWaiter;
      if (waiter == null || waiter.isCompleted) return;
      waiter.completeError(failure);
      return;
    }
    final waiter = _frameWaiter;
    if (waiter == null || waiter.isCompleted) return;
    if (_pendingBodies.isEmpty) return;
    waiter.complete(_pendingBodies.removeAt(0));
  }

  Future<void> _send(SyncWireMessage message) async {
    final payload = Uint8List.fromList(utf8.encode(message.encode()));
    final sealer = _sealer;
    // Sealed frames carry their own length prefix; the cleartext ones must carry
    // the same one, because [_onChunk] runs *every* incoming byte through the
    // FrameAssembler before it knows which kind of frame it has. Without it the
    // hello's own `{\u0022ty` reads as a two-billion-byte length and the pairing
    // dies at `payloadTooLarge` before a code is ever shown.
    final bytes =
        sealer == null ? FrameAssembler.prefix(payload) : sealer.seal(payload);
    await _pipe?.send(bytes);
  }

  Future<void> _sendSafely(SyncWireMessage message) async {
    try {
      await _send(message);
    } on Object catch (error) {
      _logger.d('sync: could not send rejection (${error.runtimeType})');
    }
  }

  // ── Teardown ─────────────────────────────────────────────────────────

  Future<void> _fail(SyncFailure failure) async {
    _logger.d('sync session failed: ${failure.reason.name}');
    _emit(
      SessionFailed(
        reason: failure.reason,
        rejection: failure.detail,
      ),
    );
  }

  void _emit(SyncSessionEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  Future<void> _close() => _dispose();

  Future<void> _dispose() async {
    if (!_active) return;
    _active = false;
    _windowTimer?.cancel();
    _windowTimer = null;
    if (!_codeDecision.isCompleted) _codeDecision.complete(false);
    if (!_peerReject.isCompleted) {
      _peerReject.complete(RejectionCode.unspecified);
    }
    _frameWatchdog?.cancel();
    _frameWatchdog = null;
    await _inboundSubscription?.cancel();
    _inboundSubscription = null;
    await _pipe?.close();
    _pipe = null;
    await _listener?.close();
    await _discoveryStop?.call();
    _keys?.destroy();
    _keys = null;
    if (!_events.isClosed) {
      // `close()` on a stream that never had a listener never completes, and
      // `abort()` would then wait forever on a session that is already dead. In
      // the app the screen always listens; a teardown path that does not must
      // still finish.
      if (_events.hasListener) {
        await _events.close();
      } else {
        unawaited(_events.close());
      }
    }
  }

  Uint8List _bytes(int length) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return bytes;
  }

  /// The label shown when a peer never sent its meta. Not a translation: it is
  /// a placeholder that a screen replaces with its own localized text.
  static const String _unknownLabel = 'Mamadera';

  /// The peer's frames before the confirm exchange travel in the clear: its
  /// commitment, its hello, and its confirm. Everything after is sealed. The
  /// count is protocol, not state — see [_pendingBodies].
  static const int _preConfirmFrames = 3;

  /// Hard ceiling on frames buffered while nobody is reading them.
  static const int _maxPendingFrames = 16;

  static final Logger _logger = appLogger();
}

/// One received frame, with the cleartext/sealed classification fixed when it
/// arrived, not when it is read.
class _PendingFrame {
  const _PendingFrame({required this.body, required this.sealed});

  final Uint8List body;
  final bool sealed;
}
