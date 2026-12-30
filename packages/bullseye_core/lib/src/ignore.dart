/// Gitignore-style path matching for workspace scans.
///
/// Supported: comments, blank lines, `!` negation, leading `/` anchoring,
/// patterns with an inner `/` (anchored), trailing `/` (directories only),
/// `*`, `?`, `[...]`, `**` and `\` escapes. Like git, a file cannot be
/// re-included when one of its parent directories is excluded.
///
/// Inputs are bounded and invalid patterns throw [IgnoreFormatException]
/// instead of being dropped.
library;

const maxIgnorePatterns = 10000;
const maxIgnorePatternLength = 1024;
const maxIgnoreFileBytes = 1 << 20;

final class IgnoreFormatException extends FormatException {
  const IgnoreFormatException(super.message, [super.source]);
}

final class IgnoreRule {
  IgnoreRule._(
    this.source,
    this._parts,
    this._anchored,
    this.negated,
    this.dirOnly,
  );

  final String source;
  final List<_Part> _parts;
  final bool _anchored;
  final bool negated;
  final bool dirOnly;

  bool matches(String path, {required bool isDir}) {
    if (dirOnly && !isDir) return false;
    final segments = path.split('/');
    if (!_anchored) {
      // A pattern without `/` matches the final path segment at any depth.
      final only = _parts.single;
      return only.doubleStar || only.matches(segments.last);
    }
    return _matchParts(_parts, segments);
  }
}

final class IgnoreRules {
  const IgnoreRules._(this._rules);

  static const empty = IgnoreRules._([]);

  factory IgnoreRules.parse(String text, {String origin = 'ignore'}) {
    final rules = <IgnoreRule>[];
    for (final raw in text.split('\n')) {
      final rule = _parseLine(raw, origin);
      if (rule == null) continue;
      if (rules.length >= maxIgnorePatterns) {
        throw IgnoreFormatException(
          '$origin has more than $maxIgnorePatterns patterns',
        );
      }
      rules.add(rule);
    }
    return IgnoreRules._(List.unmodifiable(rules));
  }

  final List<IgnoreRule> _rules;

  int get length => _rules.length;

  /// Later rules win, so layered sources keep their precedence.
  IgnoreRules followedBy(IgnoreRules other) =>
      IgnoreRules._(List.unmodifiable([..._rules, ...other._rules]));

  /// [path] is root-relative with `/` separators and no leading slash.
  bool ignores(String path, {required bool isDir}) {
    final parts = path.split('/');
    for (var i = 0; i < parts.length; i++) {
      final prefix = parts.sublist(0, i + 1).join('/');
      final dir = i < parts.length - 1 || isDir;
      var decision = false;
      for (final rule in _rules) {
        if (rule.matches(prefix, isDir: dir)) decision = !rule.negated;
      }
      if (decision) return true;
    }
    return false;
  }
}

IgnoreRule? _parseLine(String raw, String origin) {
  var line = raw.endsWith('\r') ? raw.substring(0, raw.length - 1) : raw;
  // Trailing spaces are dropped unless escaped.
  while (line.endsWith(' ') && !line.endsWith('\\ ')) {
    line = line.substring(0, line.length - 1);
  }
  if (line.isEmpty || line.startsWith('#')) return null;
  if (line.length > maxIgnorePatternLength) {
    throw IgnoreFormatException(
      '$origin pattern exceeds $maxIgnorePatternLength characters',
    );
  }
  if (line.contains('\u0000')) {
    throw IgnoreFormatException('$origin pattern contains NUL', line);
  }
  var negated = false;
  if (line.startsWith('!')) {
    negated = true;
    line = line.substring(1);
  } else if (line.startsWith('\\!') || line.startsWith('\\#')) {
    line = line.substring(1);
  }
  var dirOnly = false;
  if (line.endsWith('/')) {
    dirOnly = true;
    line = line.substring(0, line.length - 1);
  }
  final anchored = line.contains('/');
  if (line.startsWith('/')) line = line.substring(1);
  if (line.isEmpty) {
    throw IgnoreFormatException('$origin has an empty pattern', raw);
  }
  final parts = line.split('/');
  if (parts.any((p) => p.isEmpty || p == '.' || p == '..')) {
    throw IgnoreFormatException(
      '$origin pattern has an empty, "." or ".." segment',
      raw,
    );
  }
  return IgnoreRule._(
    raw,
    [for (final p in parts) _Part.parse(p, raw, origin)],
    anchored,
    negated,
    dirOnly,
  );
}

/// One path segment of a pattern: `**` or a glob over a single segment.
final class _Part {
  _Part._(this.doubleStar, this._tokens);

  final bool doubleStar;
  final List<_Token> _tokens;

  factory _Part.parse(String glob, String raw, String origin) {
    if (glob == '**') return _Part._(true, const []);
    final tokens = <_Token>[];
    var i = 0;
    while (i < glob.length) {
      final c = glob[i];
      switch (c) {
        case '*':
          while (i + 1 < glob.length && glob[i + 1] == '*') {
            i++;
          }
          tokens.add(const _Token.star());
        case '?':
          tokens.add(const _Token.any());
        case '\\':
          if (i + 1 >= glob.length) {
            throw IgnoreFormatException(
              '$origin pattern ends with a lone backslash',
              raw,
            );
          }
          i++;
          tokens.add(_Token.literal(glob.codeUnitAt(i)));
        case '[':
          final close = glob.indexOf(']', i + 2);
          if (close < 0) {
            tokens.add(_Token.literal(c.codeUnitAt(0)));
          } else {
            tokens.add(_Token.charClass(glob.substring(i + 1, close)));
            i = close;
          }
        default:
          tokens.add(_Token.literal(c.codeUnitAt(0)));
      }
      i++;
    }
    return _Part._(false, List.unmodifiable(tokens));
  }

  /// Linear-time wildcard match (single-star backtracking, no regex).
  bool matches(String text) {
    var t = 0, s = 0, star = -1, mark = 0;
    while (s < text.length) {
      if (t < _tokens.length && _tokens[t].isStar) {
        star = t++;
        mark = s;
      } else if (t < _tokens.length && _tokens[t].accepts(text.codeUnitAt(s))) {
        t++;
        s++;
      } else if (star >= 0) {
        t = star + 1;
        s = ++mark;
      } else {
        return false;
      }
    }
    while (t < _tokens.length && _tokens[t].isStar) {
      t++;
    }
    return t == _tokens.length;
  }
}

final class _Token {
  const _Token.star()
    : isStar = true,
      _kind = 0,
      _char = 0,
      _ranges = const [],
      _negate = false;
  const _Token.any()
    : isStar = false,
      _kind = 1,
      _char = 0,
      _ranges = const [],
      _negate = false;
  const _Token.literal(this._char)
    : isStar = false,
      _kind = 2,
      _ranges = const [],
      _negate = false;
  _Token.charClass(String body)
    : isStar = false,
      _kind = 3,
      _char = 0,
      _negate = body.startsWith('!') || body.startsWith('^'),
      _ranges = _parseRanges(
        body.startsWith('!') || body.startsWith('^') ? body.substring(1) : body,
      );

  final bool isStar;
  final int _kind;
  final int _char;
  final List<(int, int)> _ranges;
  final bool _negate;

  bool accepts(int unit) => switch (_kind) {
    1 => true,
    2 => unit == _char,
    _ => _ranges.any((r) => unit >= r.$1 && unit <= r.$2) != _negate,
  };

  static List<(int, int)> _parseRanges(String body) {
    final out = <(int, int)>[];
    var i = 0;
    while (i < body.length) {
      var lo = body.codeUnitAt(i);
      if (lo == 0x5c && i + 1 < body.length) lo = body.codeUnitAt(++i);
      if (i + 2 < body.length && body[i + 1] == '-') {
        var hi = body.codeUnitAt(i + 2);
        var skip = 2;
        if (hi == 0x5c && i + 3 < body.length) {
          hi = body.codeUnitAt(i + 3);
          skip = 3;
        }
        out.add(lo <= hi ? (lo, hi) : (hi, lo));
        i += skip + 1;
      } else {
        out.add((lo, lo));
        i++;
      }
    }
    return List.unmodifiable(out);
  }
}

/// Anchored match of pattern parts against path segments. `**` matches zero
/// or more segments, except a trailing `**` which needs at least one.
bool _matchParts(List<_Part> parts, List<String> segments) {
  final memo = <int, bool>{};
  bool go(int i, int j) {
    final key = i * (segments.length + 1) + j;
    return memo[key] ??= () {
      if (i == parts.length) return j == segments.length;
      final part = parts[i];
      if (part.doubleStar) {
        if (i == parts.length - 1) return j < segments.length;
        for (var k = j; k <= segments.length; k++) {
          if (go(i + 1, k)) return true;
        }
        return false;
      }
      return j < segments.length &&
          part.matches(segments[j]) &&
          go(i + 1, j + 1);
    }();
  }

  return go(0, 0);
}
