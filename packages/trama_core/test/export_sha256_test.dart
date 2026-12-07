import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:test/test.dart';
import 'package:trama_core/export.dart';

String _hash(String text) => sha256(utf8.encode(text));

void main() {
  test('vetores conhecidos', () {
    expect(
      _hash(''),
      'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    );
    expect(
      _hash('abc'),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
    expect(
      _hash('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
      '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
    );
  });

  test('um milhão de "a"', () {
    expect(
      sha256(List.filled(1000000, 0x61)),
      'cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0',
    );
  });

  test('mensagens na fronteira de bloco', () {
    const expected = {
      55: '9f4390f8d30c2dd92ec9f095b65e2b9ae9b0a925a5258e241c9f1e910f734318',
      56: 'b35439a4ac6f0948b6d6f9e3c6af0f5f590ce20f1bde7090ef7970686ec6738a',
      63: '7d3e74a05d7db15bce4ad9ec0658ea98e3f06eeecf16b4c6fff2da457ddc2f34',
      64: 'ffe054fe7ae0cb6dc65c3af9b61d5209f439851db43d0ba5997337df154668eb',
      65: '635361c48bb9eab14198e76ea8ab7f1a41685d6ad62aa9146d301d4f17eb0ae0',
      119: '31eba51c313a5c08226adf18d4a359cfdfd8d2e816b13f4af952f7ea6584dcfb',
      120: '2f3d335432c70b580af0e8e1b3674a7c020d683aa5f73aaaedfdc55af904c21c',
    };
    for (final MapEntry(key: length, value: hash) in expected.entries) {
      expect(_hash('a' * length), hash, reason: '$length bytes');
    }
  });

  test('confere com shasum -a 256', () async {
    final shasum = await _which('shasum');
    if (shasum == null) {
      markTestSkipped('shasum não está disponível');
      return;
    }
    final directory = await Directory.systemTemp.createTemp('trama_sha_');
    addTearDown(() => directory.delete(recursive: true));
    final random = Random(42);
    for (final length in [0, 1, 55, 56, 64, 127, 128, 1000, 4096]) {
      final bytes = [for (var i = 0; i < length; i++) random.nextInt(256)];
      final file = File('${directory.path}/m$length.bin')
        ..writeAsBytesSync(bytes);
      final result = await Process.run(shasum, ['-a', '256', file.path]);
      expect(result.exitCode, 0);
      final expected = (result.stdout as String).split(' ').first;
      expect(sha256(bytes), expected, reason: '$length bytes');
    }
  });
}

Future<String?> _which(String command) async {
  try {
    final result = await Process.run('which', [command]);
    final path = (result.stdout as String).trim();
    return result.exitCode == 0 && path.isNotEmpty ? path : null;
  } on ProcessException {
    return null;
  }
}
