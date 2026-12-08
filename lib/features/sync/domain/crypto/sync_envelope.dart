import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../model/sync_failure.dart';
import '../model/sync_limits.dart';

/// The document envelope — decision **D-B2 (b)**, in code.
///
/// The payload inside is the **export-format-6 document, in plaintext, held in
/// memory only**, sealed with the pairing key. That is a consequence of a fact
/// the plan measured rather than assumed: format 6 *decrypts* notes on purpose
/// ("a backup the recipient cannot read is no backup"), and it decrypts them
/// under *this* device's at-rest master key. A peer holding that ciphertext
/// could never read it — so a "ciphertext-only" wire format would not have been
/// a privacy win, it would have been a sync feature that cannot show you your
/// own notes. Wrapping the plaintext document in a pairing-keyed AEAD gets the
/// same property at the layer where it belongs: the wire carries ciphertext, the
/// merge core stays untouched, and the plaintext lifetime is the in-memory
/// promise the importer already makes.
///
/// Pinned by `test/features/sync/domain/crypto/sync_envelope_test.dart`: an
/// envelope round-trips to the same document `ExportRepository` produced, and a
/// one-byte change to any header field makes it refuse to open.
class SyncEnvelope {
  const SyncEnvelope._({
    required this.document,
    required this.senderDeviceId,
    required this.sentAt,
    this.nonce,
    this.payload,
  });

  /// Seals an export document for one direction of one pairing, ready to
  /// [encode].
  ///
  /// [nonce] is a fresh 12 random bytes from the caller: the envelope key lives
  /// as long as the pairing does, so the uniqueness obligation sits with each
  /// send, not with the key.
  factory SyncEnvelope.seal({
    required String document,
    required Uint8List key,
    required String senderDeviceId,
    required Uint8List nonce,
    DateTime? sentAtUtc,
  }) {
    if (nonce.length != 12) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'envelope nonce must be 12 bytes',
      );
    }
    final documentBytes = utf8.encode(document).length;
    if (documentBytes > SyncLimits.maxDocumentBytes) {
      throw const SyncFailure(
        SyncFailureReason.payloadTooLarge,
        detail: 'document over the sync ceiling',
      );
    }

    final sent = (sentAtUtc ?? DateTime.now()).toUtc();
    final payload = _aesGcm(
      forEncryption: true,
      key: key,
      nonce: nonce,
      additionalData: _headerString(
        senderDeviceId: senderDeviceId,
        sentAtUtc: sent,
        documentBytes: documentBytes,
      ),
      input: Uint8List.fromList(utf8.encode(document)),
    );

    return SyncEnvelope._(
      document: document,
      senderDeviceId: senderDeviceId,
      sentAt: sent,
      nonce: nonce,
      payload: payload,
    );
  }

  /// Opens a peer's envelope, or refuses.
  ///
  /// Order matters, and it is the whole security story: check the versions,
  /// check the declared size, decrypt (the tag is what verifies the sender, the
  /// timestamp and the length together), then check the real size. Nothing is
  /// returned before the tag verifies, and the header is re-derived from the
  /// *received* field values — so rewriting any of them fails the tag rather
  /// than reaching a parser that would have to notice.
  factory SyncEnvelope.open({
    required String envelopeJson,
    required Uint8List key,
    required String expectedSenderDeviceId,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(envelopeJson);
    } on FormatException catch (error) {
      throw SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: error.message,
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'envelope is not an object',
      );
    }

    if (decoded['wireType'] != wireType ||
        decoded['envelopeVersion'] != envelopeVersion) {
      throw const SyncFailure(
        SyncFailureReason.unsupportedVersion,
        detail: 'envelope',
      );
    }
    if (decoded['syncFormatVersion'] != syncFormatVersion) {
      throw const SyncFailure(
        SyncFailureReason.unsupportedVersion,
        detail: 'sync format',
      );
    }

    final sender = decoded['senderDeviceId'];
    final sentAtText = decoded['sentAt'];
    final documentBytes = decoded['documentBytes'];
    final nonceText = decoded['nonce'];
    final payloadText = decoded['payload'];
    if (sender is! String ||
        sentAtText is! String ||
        documentBytes is! int ||
        nonceText is! String ||
        payloadText is! String) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'envelope fields',
      );
    }

    final sentAt = DateTime.tryParse(sentAtText);
    if (sentAt == null) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'sentAt',
      );
    }
    if (documentBytes > SyncLimits.maxDocumentBytes) {
      throw const SyncFailure(
        SyncFailureReason.payloadTooLarge,
        detail: 'declared document size',
      );
    }

    final Uint8List nonce;
    final Uint8List payload;
    try {
      nonce = base64Decode(nonceText);
      payload = base64Decode(payloadText);
    } on FormatException catch (error) {
      throw SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'base64: ${error.message}',
      );
    }
    if (nonce.length != 12) {
      throw const SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'envelope nonce',
      );
    }

    final Uint8List plaintext;
    try {
      plaintext = _aesGcm(
        forEncryption: false,
        key: key,
        nonce: nonce,
        additionalData: _headerString(
          senderDeviceId: sender,
          sentAtUtc: sentAt,
          documentBytes: documentBytes,
        ),
        input: payload,
      );
    } on InvalidCipherTextException catch (error) {
      throw SyncFailure(
        SyncFailureReason.authenticationFailed,
        detail: error.message,
      );
    }

    if (sender != expectedSenderDeviceId ||
        plaintext.length > SyncLimits.maxDocumentBytes) {
      // A sender that does not match the pairing is not a parse problem: the
      // envelope was sealed by somebody else, or for somebody else.
      throw const SyncFailure(
        SyncFailureReason.authenticationFailed,
        detail: 'sender or size',
      );
    }

    final String document;
    try {
      document = utf8.decode(plaintext);
    } on FormatException catch (error) {
      throw SyncFailure(
        SyncFailureReason.malformedMessage,
        detail: 'document is not utf-8: ${error.message}',
      );
    }

    return SyncEnvelope._(
      document: document,
      senderDeviceId: sender,
      sentAt: sentAt,
    );
  }

  /// The document, exactly as the exporter wrote it. Goes to `parseExport`.
  final String document;

  /// Who claims to have sent it — checked against the pairing, never trusted
  /// from the header alone.
  final String senderDeviceId;

  /// When the sender sealed it. Bound into the tag, so it cannot be edited.
  final DateTime sentAt;

  /// The sealing nonce and ciphertext: present on a sealed envelope, absent on
  /// an opened one. Fields rather than a second class because there is only one
  /// shape here — seal it, encode it, or open it.
  final Uint8List? nonce;

  /// See [nonce]. Never logged: this is the ciphertext of a person's records.
  final Uint8List? payload;

  static const String wireType = 'mamadera-sync-envelope';

  /// The envelope's own version.
  ///
  /// Independent of `exportFormatVersion` (the document's) and of the transport
  /// protocol version, on purpose: three things that change on three different
  /// clocks must not share one number.
  static const int envelopeVersion = 1;

  /// Which document shape this envelope carries. `1` = export format 6.
  ///
  /// A new merge contract bumps this, and a peer that does not know it says so
  /// instead of mis-parsing a document.
  static const int syncFormatVersion = 1;

  /// The envelope as it travels: the JSON body of a `syncDocument` frame.
  String encode() => jsonEncode(<String, Object?>{
        'wireType': wireType,
        'envelopeVersion': envelopeVersion,
        'syncFormatVersion': syncFormatVersion,
        'senderDeviceId': senderDeviceId,
        'sentAt': sentAt.toIso8601String(),
        'documentBytes': utf8.encode(document).length,
        'nonce': base64Encode(nonce!),
        'payload': base64Encode(payload!),
      });

  static const String _aadPrefix = 'mamadera-envelope-aad-v1';

  /// The bytes authenticated along with the document.
  ///
  /// Every header field a relay could usefully edit is in here, so editing one
  /// is a failed tag, not a successful spoof.
  static String _headerString({
    required String senderDeviceId,
    required DateTime sentAtUtc,
    required int documentBytes,
  }) =>
      '$_aadPrefix|$envelopeVersion|$syncFormatVersion|$senderDeviceId'
      '|${sentAtUtc.toIso8601String()}|$documentBytes';
}

/// AES-256-GCM with a 128-bit tag.
///
/// PointyCastle's `process` does the whole buffer in one go and throws
/// [InvalidCipherTextException] on the way out when the tag does not verify, so
/// there is no path on which plaintext from a failing decryption is returned.
Uint8List _aesGcm({
  required bool forEncryption,
  required Uint8List key,
  required Uint8List nonce,
  required String additionalData,
  required Uint8List input,
}) {
  final cipher = GCMBlockCipher(AESEngine())
    ..init(
      forEncryption,
      AEADParameters(
        KeyParameter(key),
        128,
        nonce,
        Uint8List.fromList(utf8.encode(additionalData)),
      ),
    );
  return cipher.process(input);
}
