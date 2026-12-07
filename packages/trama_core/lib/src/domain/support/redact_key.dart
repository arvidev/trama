/// A rule that picks the keys whose values observers never see.
///
/// Register the rules with `TramaRegistry.redactKeys`; they replace
/// [RedactKey.defaults]. To add to the defaults, spread them:
///
/// ```dart
/// registry.redactKeys([
///   ...RedactKey.defaults,
///   RedactKey('cpf'),                // `cpf`, `CPF`
///   RedactKey.contains('email'),     // `email`, `userEmail`, `emails`
///   RedactKey.startsWith('card'),    // `card`, `cardNumber`
///   RedactKey.endsWith('token'),     // `token`, `accessToken`
///   RedactKey.regex(r'^(cpf|cnpj)$'),
///   RedactKey.where((key) => key.length == 11),
/// ]);
/// ```
///
/// Upper and lower case are the same letter unless `ignoreCase` is `false`.
/// A rule looks at the keys of maps at any depth, at the segments of a state
/// path (`user.password`) and at the names of screen parameters, action
/// arguments, headers and query parameters.
final class RedactKey {
  /// The key that is [key].
  ///
  /// `RedactKey('email')` also picks `Email` and `EMAIL`, unless
  /// [ignoreCase] is `false`.
  const RedactKey(String key, {bool ignoreCase = true})
    : this._(_Kind.exact, key, ignoreCase, null);

  /// Every key that contains [text].
  const RedactKey.contains(String text, {bool ignoreCase = true})
    : this._(_Kind.contains, text, ignoreCase, null);

  /// Every key that starts with [text].
  const RedactKey.startsWith(String text, {bool ignoreCase = true})
    : this._(_Kind.startsWith, text, ignoreCase, null);

  /// Every key that ends with [text].
  const RedactKey.endsWith(String text, {bool ignoreCase = true})
    : this._(_Kind.endsWith, text, ignoreCase, null);

  /// Every key in which the regular expression [pattern] finds a match.
  ///
  /// It matches anywhere in the key: use `^` and `$` for the whole key, as
  /// in `RedactKey.regex(r'^(cpf|cnpj)$')`. An invalid [pattern] picks every
  /// key: when in doubt, the value is hidden.
  const RedactKey.regex(String pattern, {bool ignoreCase = true})
    : this._(_Kind.regex, pattern, ignoreCase, null);

  /// Every key for which [test] returns `true`.
  ///
  /// It runs only while an observation is being prepared for the observers.
  /// If it throws, the key is picked: when in doubt, the value is hidden.
  const RedactKey.where(bool Function(String key) test)
    : this._(_Kind.where, '', false, test);

  const RedactKey._(this._kind, this._text, this._ignoreCase, this._test);

  final _Kind _kind;
  final String _text;
  final bool _ignoreCase;
  final bool Function(String key)? _test;

  /// The rules used when the app sets none: personal data and secrets that
  /// show up in screens and requests, each with the rule that avoids the
  /// obvious false positives.
  ///
  /// | Word | Rule | Picks | Leaves |
  /// |---|---|---|---|
  /// | `password`, `passwd` | contains | `newPassword`, `user_passwd` | |
  /// | `secret`, `token`, `cookie`, `session`, `pin`, `otp`, `cvv`, `cvc`, `cpf`, `cnpj` | whole word | `clientSecret`, `access_token`, `Set-Cookie`, `sessionId`, `pinCode`, `smsOtp`, `CVV2`, `userCpf` | `secretary`, `tokenizer`, `possession`, `shipping`, `spinner`, `pinned`, `footprint` |
  /// | `authorization` | ends with | `Authorization`, `Proxy-Authorization` | `authorizationStatus` |
  /// | `card number` | whole words | `cardNumber`, `card_number`, `CARD-NUMBER` | `discardNumber` |
  ///
  /// A whole word is a word of the key in camelCase, PascalCase, snake_case,
  /// kebab-case or UPPER_CASE, singular or plural.
  ///
  /// A build with `--dart-define=trama.redactKeys=...` starts from the rules
  /// of the define instead (see [fromDefine]).
  static final List<RedactKey> defaults = List.unmodifiable([
    const RedactKey.contains('password'),
    const RedactKey.contains('passwd'),
    RedactKey.word('secret'),
    RedactKey.word('token'),
    const RedactKey.endsWith('authorization'),
    RedactKey.word('cookie'),
    RedactKey.word('session'),
    RedactKey.word('pin'),
    RedactKey.word('cvv'),
    RedactKey.word('cvc'),
    RedactKey.word('card number'),
    RedactKey.word('cpf'),
    RedactKey.word('cnpj'),
    RedactKey.word('otp'),
  ]);

  /// The rules a build starts with: those of
  /// `--dart-define=trama.redactKeys=...` when it is set, [defaults]
  /// otherwise.
  static final List<RedactKey> initial = _defined.isEmpty
      ? defaults
      : List.unmodifiable(fromDefine(_defined));

  /// Every key that has [phrase] as whole words, as in [defaults]:
  /// `RedactKey.word('pin')` picks `pin`, `pinCode`, `user_pin`, `userPin`
  /// and `PIN`, but not `shipping`, `spinner` or `pinned`;
  /// `RedactKey.word('card number')` picks `cardNumber`, `card_number` and
  /// `CARD-NUMBER`. A trailing `s` (plural) is accepted.
  factory RedactKey.word(String phrase) =>
      RedactKey.regex(_wordPattern(phrase), ignoreCase: false);

  /// Reads the rules of a `--dart-define=trama.redactKeys=...` list, where
  /// `*` stands for any text: `cpf` is [RedactKey.new], `*email*`
  /// [RedactKey.contains], `card*` [RedactKey.startsWith] and `*token`
  /// [RedactKey.endsWith]. Empty items are skipped.
  ///
  /// ```dart
  /// RedactKey.fromDefine('cpf,*email*,card*,*token');
  /// ```
  static List<RedactKey> fromDefine(String define) {
    final keys = <RedactKey>[];
    for (final item in define.split(',')) {
      final rule = item.trim();
      final open = rule.length > 1 && rule.startsWith('*');
      final close = rule.length > 1 && rule.endsWith('*');
      final text = rule.substring(
        open ? 1 : 0,
        rule.length - (close ? 1 : 0),
      );
      if (text.isEmpty || text == '*') continue;
      keys.add(
        open && close
            ? RedactKey.contains(text)
            : open
            ? RedactKey.endsWith(text)
            : close
            ? RedactKey.startsWith(text)
            : RedactKey(text),
      );
    }
    return keys;
  }

  /// Whether this rule picks [key].
  bool matches(String key) {
    if (_test case final test?) {
      try {
        return test(key);
      } catch (_) {
        return true;
      }
    }
    if (_kind == _Kind.regex) {
      final regex = _compiled(this);
      return regex == null || regex.hasMatch(key);
    }
    final text = _ignoreCase ? _text.toLowerCase() : _text;
    final name = _ignoreCase ? key.toLowerCase() : key;
    return switch (_kind) {
      _Kind.contains => name.contains(text),
      _Kind.startsWith => name.startsWith(text),
      _Kind.endsWith => name.endsWith(text),
      _ => name == text,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RedactKey &&
          other._kind == _kind &&
          other._text == _text &&
          other._ignoreCase == _ignoreCase &&
          other._test == _test;

  @override
  int get hashCode => Object.hash(_kind, _text, _ignoreCase, _test);

  @override
  String toString() {
    if (_kind == _Kind.where) return 'RedactKey.where';
    final name = _kind == _Kind.exact ? '' : '.${_kind.name}';
    final caseFlag = _ignoreCase ? '' : ', ignoreCase: false';
    return 'RedactKey$name("$_text"$caseFlag)';
  }
}

enum _Kind { exact, contains, startsWith, endsWith, regex, where }

/// `--dart-define=trama.redactKeys=cpf,*email*` replaces the defaults.
const String _defined = String.fromEnvironment('trama.redactKeys');

/// The patterns of `RedactKey.regex` rules, compiled once; `false` for an
/// invalid one.
final Expando<Object> _regexes = Expando<Object>();

RegExp? _compiled(RedactKey rule) {
  final compiled = _regexes[rule] ??= _compile(rule);
  return compiled is RegExp ? compiled : null;
}

Object _compile(RedactKey rule) {
  try {
    return RegExp(rule._text, caseSensitive: !rule._ignoreCase);
  } on FormatException {
    return false;
  }
}

/// A case-sensitive pattern that finds [phrase] as whole words of an
/// identifier: lower case after the start or a separator, Capitalized
/// anywhere (camelCase and PascalCase) or UPPER CASE outside another upper
/// case word; never followed by a letter of the same case.
String _wordPattern(String phrase) {
  final words = [
    for (final word in phrase.toLowerCase().split(' '))
      if (word.isNotEmpty) RegExp.escape(word),
  ];
  if (words.isEmpty) throw ArgumentError.value(phrase, 'phrase', 'is empty');
  String capital(String word) => word[0].toUpperCase() + word.substring(1);
  const separator = r'[-_. ]?';
  final tail = [
    for (final word in words.skip(1)) '$separator(?:$word|${capital(word)})',
  ].join();
  final lower = '${words.first}$tail';
  final capitalized = '${capital(words.first)}$tail';
  final upper = [for (final word in words) word.toUpperCase()].join(separator);
  return '(?:^|[^A-Za-z0-9])$lower(?:s)?(?![a-z])'
      '|$capitalized(?:s)?(?![a-z])'
      '|(?:^|[^A-Z])$upper(?:S)?(?![A-Z])';
}
