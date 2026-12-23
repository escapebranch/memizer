// Everything that must hold before a change is pushed, in one command that
// works on any computer:
//
//     dart run tool/check.dart          format, analyze and test
//     dart run tool/check.dart --fix    first fix what can be fixed
//
// CI runs the same (.github/workflows/ci.yml). The checks run side by side,
// and only the output of the ones that fail is shown.
import 'dart:io';

Future<void> main(List<String> arguments) async {
  if (arguments.contains('--fix')) {
    await _run('dart', ['fix', '--apply']);
    await _run('dart', ['format', '.']);
  }

  final results = await Future.wait([
    _check('Format', 'dart', [
      'format',
      '--output=none',
      '--set-exit-if-changed',
      '.',
    ]),
    _check('Analyze', 'flutter', ['analyze']),
    _check('Test', 'flutter', ['test', '--reporter=failures-only']),
  ]);
  exitCode = results.every((passed) => passed) ? 0 : 1;
}

Future<bool> _check(String name, String command, List<String> arguments) async {
  final result = await _run(command, arguments);
  final passed = result.exitCode == 0;
  stdout.writeln('${passed ? '✓' : '✗'} $name');
  if (!passed) stdout.writeln('${result.stdout}${result.stderr}');
  return passed;
}

/// Through the shell, because on Windows these commands are scripts.
Future<ProcessResult> _run(String command, List<String> arguments) =>
    Process.run(command, arguments, runInShell: true);
