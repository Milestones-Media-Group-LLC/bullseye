import 'package:bullseye_core/bullseye_core.dart';
import 'package:test/test.dart';

bool ig(String rules, String path, {bool dir = false}) =>
    IgnoreRules.parse(rules).ignores(path, isDir: dir);

void main() {
  group('gitignore semantics', () {
    test('comments, blanks, CRLF and trailing spaces', () {
      expect(ig('# note\n\n*.log  \r\n', 'a/b.log'), isTrue);
      expect(ig('\\#file', '#file'), isTrue);
      expect(ig('# not a rule', 'x'), isFalse);
    });
    test('unanchored pattern matches at any depth', () {
      expect(ig('tmp', 'tmp', dir: true), isTrue);
      expect(ig('tmp', 'a/b/tmp', dir: true), isTrue);
      expect(ig('tmp', 'a/tmpx'), isFalse);
    });
    test('leading slash and inner slash anchor to the root', () {
      expect(ig('/gen', 'gen', dir: true), isTrue);
      expect(ig('/gen', 'a/gen', dir: true), isFalse);
      expect(ig('a/gen', 'a/gen', dir: true), isTrue);
      expect(ig('a/gen', 'b/a/gen', dir: true), isFalse);
    });
    test('trailing slash matches directories only', () {
      expect(ig('out/', 'out', dir: true), isTrue);
      expect(ig('out/', 'out'), isFalse);
      expect(ig('out/', 'out/x.dart'), isTrue);
    });
    test('star, question and classes do not cross slashes', () {
      expect(ig('*.dart', 'lib/a.dart'), isTrue);
      expect(ig('lib/*.dart', 'lib/a.dart'), isTrue);
      expect(ig('lib/*.dart', 'lib/x/a.dart'), isFalse);
      expect(ig('a?.dart', 'ab.dart'), isTrue);
      expect(ig('a?.dart', 'a/.dart'), isFalse);
      expect(ig('[ab].dart', 'b.dart'), isTrue);
      expect(ig('[!ab].dart', 'c.dart'), isTrue);
      expect(ig('[!ab].dart', 'a.dart'), isFalse);
    });
    test('double star forms', () {
      expect(ig('**/gen', 'a/b/gen', dir: true), isTrue);
      expect(ig('**/gen', 'gen', dir: true), isTrue);
      expect(ig('a/**', 'a/b/c.dart'), isTrue);
      expect(ig('a/**', 'a', dir: true), isFalse);
      expect(ig('a/**/z', 'a/z', dir: true), isTrue);
      expect(ig('a/**/z', 'a/b/c/z', dir: true), isTrue);
      expect(ig('a/**/z', 'a/zz', dir: true), isFalse);
    });
    test('negation: last match wins', () {
      expect(ig('*.dart\n!keep.dart', 'lib/keep.dart'), isFalse);
      expect(ig('*.dart\n!keep.dart', 'lib/other.dart'), isTrue);
      expect(ig('!keep.dart\n*.dart', 'lib/keep.dart'), isTrue);
    });
    test('cannot re-include below an excluded directory', () {
      const rules = 'gen/\n!gen/keep.dart';
      expect(ig(rules, 'gen/keep.dart'), isTrue);
    });
    test('escaped special characters are literal', () {
      expect(ig('a\\*b', 'a*b'), isTrue);
      expect(ig('a\\*b', 'axb'), isFalse);
      expect(ig('\\!x', '!x'), isTrue);
    });
  });

  group('adversarial input fails loudly', () {
    test('dot-dot and empty segments', () {
      for (final bad in ['../secret', 'a/../b', 'a//b', './a']) {
        expect(
          () => IgnoreRules.parse(bad),
          throwsA(isA<IgnoreFormatException>()),
          reason: bad,
        );
      }
    });
    test('NUL, lone backslash, oversize pattern', () {
      expect(
        () => IgnoreRules.parse('a\u0000b'),
        throwsA(isA<IgnoreFormatException>()),
      );
      expect(
        () => IgnoreRules.parse('abc\\'),
        throwsA(isA<IgnoreFormatException>()),
      );
      expect(
        () => IgnoreRules.parse('a' * (maxIgnorePatternLength + 1)),
        throwsA(isA<IgnoreFormatException>()),
      );
    });
    test('too many patterns', () {
      final many = List.generate(
        maxIgnorePatterns + 1,
        (i) => 'p$i',
      ).join('\n');
      expect(
        () => IgnoreRules.parse(many),
        throwsA(isA<IgnoreFormatException>()),
      );
    });
    test('pathological wildcards stay fast', () {
      final rules = IgnoreRules.parse('${'*a' * 200}b');
      final sw = Stopwatch()..start();
      rules.ignores('a' * 2000, isDir: false);
      expect(sw.elapsedMilliseconds, lessThan(2000));
    });
  });
}
