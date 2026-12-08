import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/api.dart' show AEADParameters, KeyParameter;
import 'package:pointycastle/block/aes.dart';
import 'package:pointycastle/block/modes/gcm.dart';

import '../application/ports/storage.dart';

/// A [TramaStorage] that encrypts every value with AES-256-GCM before
/// handing it to [storage], and decrypts it on the way back.
///
/// Each write uses a fresh random 96-bit nonce, and the storage key the
/// value is written under is bound to it as associated data: an entry
/// copied or renamed to another key does not decrypt. Only the values are
/// encrypted; the keys (such as `trama.cache/file/<sha256>`) are stored
/// as given.
///
/// `StorageCache` uses it by default, so the cached manifests, screen
/// files and `ETag`s are never kept in plain text. Wrap the storage of a
/// `PersistedState` with it to encrypt the persisted state too.
///
/// ```dart
/// // Once, on the first run: keep the key in the platform keystore.
/// final key = EncryptedStorage.newKey();
///
/// final storage = EncryptedStorage(FileStorage(dir), key: key);
/// registry.stateMiddleware(PersistedState(storage, keys: ['cart']));
/// ```
///
/// **The key.** [key] has 32 bytes (AES-256). Generate it once with
/// [newKey] or any cryptographically secure source, keep it in the
/// platform keystore (Keychain, Android Keystore) and never in the source
/// code. The constructor throws an [ArgumentError] for a key of another
/// length, without ever printing it.
///
/// **Rotation.** Pass the new key as [key] and the old ones in
/// [previousKeys]. Writes always use [key]. A value that only an old key
/// opens is returned and written again with [key] (best effort: a failed
/// write is ignored), so the stored values move to the new key as they are
/// read. Drop an old key once its values had time to move; what is still
/// under it becomes a miss.
///
/// **A value that does not decrypt** (another key, tampered bytes, a value
/// written in plain text by an older version) is a miss: [read] deletes it
/// and returns `null`. It never throws for it and never returns the stored
/// bytes. Errors of [storage] itself (a disk failure) reach the caller.
final class EncryptedStorage implements TramaStorage {
  /// Encrypts the values of [storage] with [key]; [previousKeys] are only
  /// used to read values written before a rotation.
  ///
  /// Throws an [ArgumentError] when [key] or one of [previousKeys] does not
  /// have 32 bytes.
  EncryptedStorage(
    this.storage, {
    required List<int> key,
    List<List<int>> previousKeys = const [],
  }) : _key = _checkKey(key, 'key'),
       _previousKeys = List.unmodifiable([
         for (final (index, previous) in previousKeys.indexed)
           _checkKey(previous, 'previousKeys[$index]'),
       ]);

  /// The length, in bytes, of a key: 32 (AES-256).
  static const keyLength = 32;

  /// A new random key of [keyLength] bytes from [Random.secure], to
  /// generate once and keep in the platform keystore.
  static Uint8List newKey() {
    final random = Random.secure();
    return Uint8List.fromList([
      for (var i = 0; i < keyLength; i++) random.nextInt(256),
    ]);
  }

  /// Where the encrypted bytes go.
  final TramaStorage storage;

  final Uint8List _key;
  final List<Uint8List> _previousKeys;
  final Random _random = Random.secure();

  /// The first byte of every stored value: the version of the format
  /// `version | nonce (12) | ciphertext | tag (16)`.
  static const _version = 1;
  static const _nonceLength = 12;
  static const _tagBits = 128;
  static const _tagLength = _tagBits ~/ 8;
  static const _headerLength = 1 + _nonceLength;

  @override
  Future<List<int>?> read(String key) async {
    final stored = await storage.read(key);
    if (stored == null) return null;
    final bytes = Uint8List.fromList(stored);
    final plain = _open(key, bytes, _key);
    if (plain != null) return plain;
    for (final previous in _previousKeys) {
      final old = _open(key, bytes, previous);
      if (old == null) continue;
      try {
        await storage.write(key, _seal(key, old));
      } catch (_) {
        // Moving the value to the current key is best effort: the next
        // read tries the old key again.
      }
      return old;
    }
    try {
      await storage.delete(key);
    } catch (_) {
      // The value is a miss either way; the next write replaces it.
    }
    return null;
  }

  @override
  Future<void> write(String key, List<int> value) =>
      storage.write(key, _seal(key, value));

  @override
  Future<void> delete(String key) => storage.delete(key);

  @override
  Future<List<String>> keys({String prefix = ''}) =>
      storage.keys(prefix: prefix);

  Uint8List _seal(String key, List<int> value) {
    final nonce = Uint8List(_nonceLength);
    for (var i = 0; i < _nonceLength; i++) {
      nonce[i] = _random.nextInt(256);
    }
    final sealed = _cipher(
      encrypt: true,
      key: _key,
      nonce: nonce,
      storageKey: key,
    ).process(Uint8List.fromList(value));
    return Uint8List(_headerLength + sealed.length)
      ..[0] = _version
      ..setRange(1, _headerLength, nonce)
      ..setRange(_headerLength, _headerLength + sealed.length, sealed);
  }

  /// The plain bytes of [stored] under [key], or `null` when it is not a
  /// value of this format that [secret] opens.
  static Uint8List? _open(String key, Uint8List stored, Uint8List secret) {
    if (stored.length < _headerLength + _tagLength) return null;
    if (stored[0] != _version) return null;
    try {
      return _cipher(
        encrypt: false,
        key: secret,
        nonce: Uint8List.sublistView(stored, 1, _headerLength),
        storageKey: key,
      ).process(Uint8List.sublistView(stored, _headerLength));
    } catch (_) {
      // A wrong key or tampered bytes fail the tag check.
      return null;
    }
  }

  static GCMBlockCipher _cipher({
    required bool encrypt,
    required Uint8List key,
    required Uint8List nonce,
    required String storageKey,
  }) => GCMBlockCipher(AESEngine())
    ..init(
      encrypt,
      AEADParameters(
        KeyParameter(key),
        _tagBits,
        nonce,
        _associatedData(storageKey),
      ),
    );

  /// Binds the format version and the storage key to the ciphertext.
  static Uint8List _associatedData(String key) =>
      Uint8List.fromList([_version, ...utf8.encode(key)]);

  static Uint8List _checkKey(List<int> key, String name) {
    if (key.length != keyLength) {
      throw ArgumentError(
        'must have $keyLength bytes (AES-256), not ${key.length}. Generate '
        'one with EncryptedStorage.newKey() and keep it in the platform '
        'keystore.',
        name,
      );
    }
    for (final byte in key) {
      if (byte < 0 || byte > 255) {
        throw ArgumentError('must only hold bytes (0 to 255)', name);
      }
    }
    return Uint8List.fromList(key);
  }
}
