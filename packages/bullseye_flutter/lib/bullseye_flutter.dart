// ignore_for_file: non_constant_identifier_names

import 'package:bullseye_core/bullseye_core.dart';

const bullseyePlugin = FlutterPlugin();

class FlutterPlugin extends BullseyePlugin {
  @override
  List<RuleDefinition> get ruleDefinitions => [
    _state_future_builder,
    _state_controller_in_build,
    _ux_screenutil,
    _ux_shrink_wrap,
    _ux_greeting,
    _ux_exception_string,
    _ux_media_query_size,
    _ux_emoji_icon,
    _logic_await_setstate_without_mounted,
    _state_double_owner,
  ];

  const FlutterPlugin()
      : super(
          id: 'flutter',
          advice: 'StatefulWidget owns the union, StatelessWidget draws the switch',
        );

  @override
  String? ownerOf(TypeDecl type) {
    final name = type.supertype ?? '';
    if (name == 'StatefulWidget' || name == 'State') return 'stateful';
    if (name == 'StatelessWidget') return 'stateless';
    return null;
  }

  @override
  List<Hit> scan(ParsedFile file) {
    final hasFlutterUi = imports(file, 'package:flutter/') ||
        importsMaterial(file) ||
        importsCupertino(file) ||
        file.types.any((t) => _widgetTypes.contains(t.supertype));
    final hasScreenUtil = hasFlutterUi || imports(file, 'package:flutter_screenutil/');
    final hits = scanLines(file, [
      LineRule(
        group: _state_future_builder.category,
        rule: _state_future_builder.id,
        pattern: r'\b(FutureBuilder|StreamBuilder)\s*[<(]',
        fix: _state_future_builder.remediation,
      ),
      LineRule(
        group: _state_controller_in_build.category,
        rule: _state_controller_in_build.id,
        pattern: r'\b(TextEditingController|ScrollController|FocusNode|TabController|AnimationController)\s*\(',
        fix: _state_controller_in_build.remediation,
        inBuild: true,
      ),
      LineRule(
        group: _ux_screenutil.category,
        rule: _ux_screenutil.id,
        pattern: hasScreenUtil
            ? r'flutter_screenutil|\bScreenUtilInit\b|\.w\b|\.sp\b'
            : r'flutter_screenutil|\bScreenUtilInit\b',
        fix: _ux_screenutil.remediation,
        inStrings: true,
      ),
      LineRule(
        group: _ux_shrink_wrap.category,
        rule: _ux_shrink_wrap.id,
        pattern: r'\bshrinkWrap\s*:\s*true\b',
        fix: _ux_shrink_wrap.remediation,
      ),
      LineRule(
        group: _ux_greeting.category,
        rule: _ux_greeting.id,
        pattern: 'Welcome back|Hello,\\s|Good (morning|evening)',
        fix: _ux_greeting.remediation,
        inStrings: true,
        caseSensitive: false,
      ),
      if (hasFlutterUi)
        LineRule(
          group: _ux_exception_string.category,
          rule: _ux_exception_string.id,
          pattern: r'''\b(e|err|error|exception)\.toString\(\)|['"]Something went wrong''',
          fix: _ux_exception_string.remediation,
          inStrings: true,
        ),
      LineRule(
        group: _ux_media_query_size.category,
        rule: _ux_media_query_size.id,
        pattern: r'\bMediaQuery\.of\([^)]*\)\.size\b',
        fix: _ux_media_query_size.remediation,
      ),
      LineRule(
        group: _ux_emoji_icon.category,
        rule: _ux_emoji_icon.id,
        // Emoji blocks by code point. The analysis server's plugin runtime
        // rejects \p{Extended_Pictographic}, and ©, ® and ™ stay ordinary text.
        pattern: r'''\bText\(\s*['"][^'"]*[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]''',
        unicode: true,
        fix: _ux_emoji_icon.remediation,
        inStrings: true,
      ),
    ]);
    final codeLines = file.code.split('\n');
    for (final type in file.types) {
      if (type.supertype != 'State' && type.supertype != 'ConsumerState') continue;
      final body = codeLines.sublist(type.line - 1, type.endLine).join('\n');
      if (!RegExp(r'\bsetState\s*\(').hasMatch(body)) continue;
      if (hasFlutterUi && RegExp(r'\bawait\b').hasMatch(body) && !RegExp(r'\bmounted\b').hasMatch(body)) {
        hits.add(Hit(
          group: _logic_await_setstate_without_mounted.category,
          rule: _logic_await_setstate_without_mounted.id,
          file: file.path,
          line: type.line,
          fix: _logic_await_setstate_without_mounted.remediation,
        ));
      }
      if (RegExp(r'ref\.watch|context\.watch|BlocBuilder|Provider\.of').hasMatch(body)) {
        hits.add(Hit(
          group: _state_double_owner.category,
          rule: _state_double_owner.id,
          file: file.path,
          line: type.line,
          fix: _state_double_owner.remediation,
        ));
      }
    }
    return hits;
  }
}

const _widgetTypes = {
  'State',
  'StatefulWidget',
  'StatelessWidget',
  'ConsumerWidget',
  'ConsumerStatefulWidget',
  'ConsumerState',
  'HookWidget',
  'HookConsumerWidget',
  'StatefulHookWidget',
  'StatefulHookConsumerWidget',
};

final _state_future_builder = RuleDefinition(
  id: 'state.future_builder',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'The screen mode is a sealed union on an owner, not a builder widget.',
);

final _state_controller_in_build = RuleDefinition(
  id: 'state.controller_in_build',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Create it in initState and dispose it. A build method that constructs it leaks and resets the cursor.',
);

final _ux_screenutil = RuleDefinition(
  id: 'ux.screenutil',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Use the 4px grid and textScaler. Scaling every value from a 375 frame breaks text size.',
);

final _ux_shrink_wrap = RuleDefinition(
  id: 'ux.shrink_wrap',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Give the list a bounded viewport. shrinkWrap is an overflow hack, not a layout.',
);

final _ux_greeting = RuleDefinition(
  id: 'ux.greeting',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'The title is the page or the period.',
);

final _ux_exception_string = RuleDefinition(
  id: 'ux.exception_string',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'One sentence the person can act on, plus a retry. Never the exception text.',
);

final _ux_media_query_size = RuleDefinition(
  id: 'ux.media_query_size',
  category: 'ux',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Use the constraint you were given, or MediaQuery.sizeOf when size is really the input.',
);

final _ux_emoji_icon = RuleDefinition(
  id: 'ux.emoji_icon',
  category: 'ux',
  classification: RuleClassification.styleAdvisory,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'Emoji is not an icon. Use the one icon family, or none.',
);

final _logic_await_setstate_without_mounted = RuleDefinition(
  id: 'logic.await_setstate_without_mounted',
  category: 'logic',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'After every await, return if the state is not mounted, then setState the next subtype.',
);

final _state_double_owner = RuleDefinition(
  id: 'state.double_owner',
  category: 'state',
  classification: RuleClassification.probableAntiPattern,
  scope: RuleScope.file,
  defaultSeverity: Severity.warning,
  requiredCapability: EvidenceCapability.pattern,
  remediation: 'One owner. The notifier, bloc, cubit, or ChangeNotifier holds the union. The widget does not also setState a copy of it.',
);
