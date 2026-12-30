import 'dart:convert';
import 'dart:io';

import 'package:bullseye_core/bullseye_core.dart';

/// Versioned baseline of existing findings keyed by `(file, rule)` count.
final class FindingsBaseline {
  const FindingsBaseline(this.counts);

  static const int currentSchemaVersion = 1;

  /// Map of `(file, rule)` -> allowed hit count.
  final Map<(String, String), int> counts;

  factory FindingsBaseline.fromHits(Iterable<Hit> hits) {
    final counts = <(String, String), int>{};
    for (final hit in hits) {
      final key = (hit.file, hit.rule);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return FindingsBaseline(counts);
  }

  factory FindingsBaseline.parse(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Baseline file must be a JSON object');
    }
    final version = decoded['schemaVersion'];
    if (version != currentSchemaVersion) {
      throw FormatException(
        'Unsupported baseline schemaVersion: $version (expected $currentSchemaVersion)',
      );
    }
    final entries = decoded['entries'];
    if (entries is! List) {
      throw const FormatException(
        'Baseline file must contain an "entries" list',
      );
    }
    final counts = <(String, String), int>{};
    for (final entry in entries) {
      if (entry is! Map<String, Object?>) {
        throw const FormatException(
          'Each baseline entry must be a JSON object',
        );
      }
      final file = entry['file'];
      final rule = entry['rule'];
      final count = entry['count'];
      if (file is! String ||
          file.isEmpty ||
          rule is! String ||
          rule.isEmpty ||
          count is! int ||
          count < 0) {
        throw const FormatException(
          'Baseline entry requires non-empty string "file", "rule", and non-negative int "count"',
        );
      }
      final key = (file, rule);
      counts[key] = (counts[key] ?? 0) + count;
    }
    return FindingsBaseline(counts);
  }

  static FindingsBaseline readFile(File file) =>
      FindingsBaseline.parse(file.readAsStringSync());

  void writeFile(File file) {
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final fileCmp = a.$1.compareTo(b.$1);
        return fileCmp != 0 ? fileCmp : a.$2.compareTo(b.$2);
      });
    final payload = <String, Object?>{
      'schemaVersion': currentSchemaVersion,
      'entries': [
        for (final key in keys)
          <String, Object?>{
            'file': key.$1,
            'rule': key.$2,
            'count': counts[key],
          },
      ],
    };
    const encoder = JsonEncoder.withIndent('  ');
    file.writeAsStringSync('${encoder.convert(payload)}\n');
  }

  /// Returns hits that exceed the allowed baseline count for their `(file, rule)`.
  List<Hit> unbaselinedHits(Iterable<Hit> hits) {
    final seen = <(String, String), int>{};
    final excess = <Hit>[];
    for (final hit in hits) {
      final key = (hit.file, hit.rule);
      final next = (seen[key] ?? 0) + 1;
      seen[key] = next;
      if (next > (counts[key] ?? 0)) {
        excess.add(hit);
      }
    }
    return excess;
  }
}
