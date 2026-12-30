/// Replaces comments with spaces and, unless [keepStrings] is set, string
/// contents too. Quotes and interpolated code (`$name`, `${expr}`) stay, as
/// does every newline and the original length, so indexes still point at the
/// raw source.
String stripDart(String source, {bool keepStrings = false}) {
  final stripper = _Stripper(source, keepStrings);
  stripper.code(interpolation: false);
  return stripper.out.toString();
}

class _Stripper {
  _Stripper(this.s, this.keepStrings);

  final String s;
  final bool keepStrings;
  final out = StringBuffer();
  var i = 0;

  void copy([int count = 1]) {
    out.write(s.substring(i, i + count));
    i += count;
  }

  void blank() {
    out.write(s[i] == '\n' ? '\n' : ' ');
    i++;
  }

  /// Code until the end of input or, inside `${`, until its closing `}`.
  void code({required bool interpolation}) {
    var depth = 0;
    while (i < s.length) {
      if (s.startsWith('//', i)) {
        while (i < s.length && s[i] != '\n') {
          blank();
        }
        continue;
      }
      if (s.startsWith('/*', i)) {
        blockComment();
        continue;
      }
      final char = s[i];
      if (char == "'" || char == '"') {
        string();
        continue;
      }
      if (interpolation) {
        if (char == '{') depth++;
        if (char == '}' && depth-- == 0) return;
      }
      copy();
    }
  }

  /// Dart block comments nest.
  void blockComment() {
    var depth = 0;
    while (i < s.length) {
      if (s.startsWith('/*', i)) {
        depth++;
        blank();
        blank();
      } else if (s.startsWith('*/', i)) {
        blank();
        blank();
        if (--depth == 0) return;
      } else {
        blank();
      }
    }
  }

  void string() {
    final raw = i > 0 && s[i - 1] == 'r' && (i == 1 || !_isWord(s[i - 2]));
    final quote = s[i];
    final width = s.startsWith(quote * 3, i) ? 3 : 1;
    final end = quote * width;
    copy(width);
    while (i < s.length && !s.startsWith(end, i)) {
      // An unterminated single-line string ends at the newline.
      if (width == 1 && s[i] == '\n') return;
      if (!raw && s[i] == r'\') {
        keepStrings ? copy() : blank();
        if (i < s.length) keepStrings ? copy() : blank();
        continue;
      }
      if (!raw && s.startsWith(r'${', i)) {
        copy(2);
        code(interpolation: true);
        if (i < s.length) copy();
        continue;
      }
      if (!raw && s[i] == r'$' && i + 1 < s.length && _isWord(s[i + 1])) {
        copy();
        while (i < s.length && _isWord(s[i])) {
          copy();
        }
        continue;
      }
      keepStrings ? copy() : blank();
    }
    if (i < s.length) copy(width);
  }
}

bool _isWord(String char) {
  final code = char.codeUnitAt(0);
  return (code >= 48 && code <= 57) ||
      (code >= 65 && code <= 90) ||
      (code >= 97 && code <= 122) ||
      char == '_';
}

int lineOf(String source, int index) {
  var line = 1;
  final end = index < source.length ? index : source.length;
  for (var i = 0; i < end; i++) {
    if (source[i] == '\n') line++;
  }
  return line;
}
