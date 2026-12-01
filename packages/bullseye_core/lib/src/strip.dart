/// Replaces comments and string contents with spaces, keeping every newline
/// and the original length so indexes still point at the raw source.
String stripDart(String source) {
  final out = StringBuffer();
  var i = 0;
  while (i < source.length) {
    if (source.startsWith('//', i)) {
      while (i < source.length && source[i] != '\n') {
        out.write(' ');
        i++;
      }
      continue;
    }
    if (source.startsWith('/*', i)) {
      out.write('  ');
      i += 2;
      while (i < source.length && !source.startsWith('*/', i)) {
        out.write(source[i] == '\n' ? '\n' : ' ');
        i++;
      }
      if (i + 1 < source.length) {
        out.write('  ');
        i += 2;
      }
      continue;
    }
    final quote = source[i];
    if (quote == "'" || quote == '"') {
      final raw = i > 0 && source[i - 1] == 'r' && (i == 1 || !_isWord(source[i - 2]));
      final triple = i + 2 < source.length && source[i + 1] == quote && source[i + 2] == quote;
      final width = triple ? 3 : 1;
      out.write(source.substring(i, i + width));
      i += width;
      final end = quote * width;
      while (i < source.length && !source.startsWith(end, i)) {
        if (!raw && source[i] == r'\') {
          out.write(' ');
          i++;
          if (i < source.length) {
            out.write(source[i] == '\n' ? '\n' : ' ');
            i++;
          }
          continue;
        }
        out.write(source[i] == '\n' ? '\n' : ' ');
        i++;
      }
      if (i < source.length) {
        out.write(end);
        i += width;
      }
      continue;
    }
    out.write(source[i]);
    i++;
  }
  return out.toString();
}

bool _isWord(String char) {
  final code = char.codeUnitAt(0);
  return (code >= 48 && code <= 57) || (code >= 65 && code <= 90) || (code >= 97 && code <= 122) || char == '_';
}

int lineOf(String source, int index) {
  var line = 1;
  final end = index < source.length ? index : source.length;
  for (var i = 0; i < end; i++) {
    if (source[i] == '\n') line++;
  }
  return line;
}
