import '../domain/command_approval_scope.dart';
import '../domain/command_risk.dart';
import '../domain/command_task_scope.dart';
import 'command_risk_analyzer.dart';

/// Assesses the risk of shell commands an MCP agent wants to run.
///
/// Standard and Bypass execution modes use [StructuredCommandRiskAnalyzer] to
/// inspect shell pipelines, wrappers, redirections, heredocs and inline scripts
/// (`sh -c`, `python -c`, `node -e`, stdin heredocs) at the command/call level
/// rather than matching raw substrings inside comments or prose. It does not
/// resolve remote environment state, aliases or arbitrary program semantics, so
/// it remains a safety net layered on user authorization, not a remote sandbox.
///
/// Rule order: blocked rules first, then mandatory confirmation rules. An
/// allowlist cannot waive confirmation for a dangerous command.
class CommandRiskPolicy {
  CommandRiskPolicy({List<RegExp> additionalSafePatterns = const []})
    : additionalSafePatterns = List.unmodifiable(additionalSafePatterns);

  static const StructuredCommandRiskAnalyzer _analyzer =
      StructuredCommandRiskAnalyzer();

  /// Retained for callers with legacy allowlists. Patterns no longer waive
  /// risk rules; unmatched commands already qualify for bypass without them.
  final List<RegExp> additionalSafePatterns;

  /// Assesses [command] under the requested policy tier:
  /// - All modes block recognized reads of system credentials.
  /// - [bypass]: keeps hard blocks and checks for irreversible machine,
  ///   OS or disk damage and remote-access lockout operations.
  /// - [destructiveOnly]: Standard-mode session-grant boundary; execution
  ///   syntax alone does not prompt, while broader deletion, cleanup, service
  ///   and account modifications still require fresh confirmation.
  /// - Default: conservative classification that also flags dynamic execution,
  ///   redirection and file replacement.
  CommandRiskAssessment assess(
    String command, {
    bool destructiveOnly = false,
    bool bypass = false,
    String? cwd,
  }) {
    if (bypass) {
      return _analyzer.assess(command, bypass: true, cwd: cwd);
    }
    if (destructiveOnly) {
      return _analyzer.assess(command, bypass: false, cwd: cwd);
    }

    final structural = _analyzer.assess(command, bypass: false, cwd: cwd);
    if (structural.level == CommandRiskLevel.blocked) {
      return structural;
    }

    final steps = literalShellSteps(command);
    if (steps != null &&
        steps.every(
          (step) =>
              isLiteralReadCommand(step.words) ||
              literalFileWritePaths(step.words) != null,
        )) {
      final targets = <String>[];
      var replacesFile = false;
      for (final step in steps) {
        targets.addAll(step.outputPaths.where((path) => path != '/dev/null'));
        final paths = literalFileWritePaths(step.words);
        if (paths != null) {
          final executable = step.words.first.split('/').last;
          targets.addAll(executable == 'cp' ? [paths.last] : paths);
          replacesFile |=
              executable == 'tee' ||
              (executable == 'cp' && !isLiteralNonClobberCopy(step.words));
        }
      }
      if (targets.any(isRawDiskDevicePath)) {
        return CommandRiskAssessment(
          level: CommandRiskLevel.blocked,
          command: command,
          matchedRule: 'redirect_to_disk_device',
        );
      }
      if (structural.disconnectRisk ||
          const {
            'remote_access_lockout',
            'system_power',
            'destructive_file_operation',
          }.contains(structural.matchedRule)) {
        return structural;
      }
      if (targets.any(
        (path) => RegExp(
          r'(^|/)\.(bashrc|zshrc|bash_profile|bash_login|zprofile|profile)$',
        ).hasMatch(path),
      )) {
        return CommandRiskAssessment(
          level: CommandRiskLevel.needsConfirm,
          command: command,
          matchedRule: 'overwrite_shell_config',
        );
      }
      final redirected = steps.any(
        (step) => step.outputPaths.any((path) => path != '/dev/null'),
      );
      return CommandRiskAssessment(
        level: replacesFile || redirected
            ? CommandRiskLevel.needsConfirm
            : CommandRiskLevel.safe,
        command: command,
        matchedRule: replacesFile
            ? 'file_overwrite'
            : redirected
            ? 'output_redirection'
            : null,
      );
    }
    final literal = literalShellCommands(command);
    // Evaluate literal read commands as argv, so a quoted search pattern or
    // filename cannot be mistaken for an executed command. Complex shell input
    // still follows the conservative text rules below.
    if (literal != null &&
        literal.every(
          (words) =>
              isLiteralReadCommand(words) || isLiteralNonClobberCopy(words),
        )) {
      return CommandRiskAssessment(
        level: CommandRiskLevel.safe,
        command: command,
      );
    }
    final assessment = _assessConservativeText(command);
    if (assessment.level != CommandRiskLevel.safe) {
      return structural.disconnectRisk && !assessment.disconnectRisk
          ? CommandRiskAssessment(
              level: assessment.level,
              matchedRule: assessment.matchedRule,
              command: assessment.command,
              disconnectRisk: true,
            )
          : assessment;
    }
    if (structural.level != CommandRiskLevel.safe) {
      return structural;
    }
    if (literal != null &&
        literal.any(
          (words) => {
            'rm',
            'rmdir',
            'unlink',
            'shred',
            'srm',
            'del',
            'delete',
            'erase',
            'rd',
            'remove-item',
            'clear-recyclebin',
          }.contains(words.first.split('/').last.toLowerCase()),
        )) {
      return CommandRiskAssessment(
        level: CommandRiskLevel.needsConfirm,
        command: command,
        matchedRule: 'file_delete',
      );
    }
    if (literal != null &&
        literal.any((words) {
          final executable = words.first.split('/').last;
          return (executable == 'rg' && !isLiteralReadCommand(words)) ||
              (executable == 'git' &&
                  ((gitSubcommandIndex(words) == null && words.length > 1) ||
                      words.any(
                        (w) =>
                            w == '--ext-diff' ||
                            w == '--textconv' ||
                            w == '--output' ||
                            w.startsWith('--output=') ||
                            w == '--exec' ||
                            w.startsWith('--exec='),
                      )));
        })) {
      return CommandRiskAssessment(
        level: CommandRiskLevel.needsConfirm,
        command: command,
        matchedRule: 'dynamic_execution',
      );
    }
    return assessment;
  }

  CommandRiskAssessment _assessConservativeText(String command) {
    final normalized = command
        .trim()
        .replaceAll(RegExp(r'''['"]'''), '')
        .replaceAll(RegExp(r'[^\S\r\n]+'), ' ');
    if (normalized.isEmpty) {
      return CommandRiskAssessment(
        level: CommandRiskLevel.safe,
        command: command,
      );
    }
    final flattened = normalized.replaceAll(RegExp(r'[\r\n]+'), ' ');
    final statements = normalized.replaceAll(RegExp(r'[\r\n]+'), ';');
    for (final rule in _rules) {
      if (rule.matches(flattened) || rule.matches(statements)) {
        return CommandRiskAssessment(
          level: rule.level,
          matchedRule: rule.id,
          command: command,
        );
      }
    }
    return CommandRiskAssessment(
      level: CommandRiskLevel.safe,
      command: command,
    );
  }
}

class _Rule {
  const _Rule(this.id, this.level, this._matcher);

  final String id;
  final CommandRiskLevel level;
  final bool Function(String command) _matcher;

  bool matches(String command) => _matcher(command);

  static _Rule regex(
    String id,
    CommandRiskLevel level,
    String pattern, {
    bool caseSensitive = true,
  }) {
    final regex = RegExp(pattern, caseSensitive: caseSensitive);
    return _Rule(id, level, regex.hasMatch);
  }
}

// Matched against the normalized command (trimmed, whitespace collapsed).
// Blocked rules come first; the first matching rule decides the outcome.
final List<_Rule> _rules = [
  // --- Blocked: never allowed, no user override. ---
  _Rule.regex(
    'dd_to_disk_device',
    CommandRiskLevel.blocked,
    r'\bdd\b[^|;&]*\bof=/dev/(rdisk|disk|sd|nvme|vd|xvd|hd|mmcblk)',
  ),
  _Rule.regex(
    'redirect_to_disk_device',
    CommandRiskLevel.blocked,
    r'>\s*/dev/(rdisk|disk|sd|nvme|vd|xvd|hd|mmcblk)',
  ),
  _Rule.regex('mkfs', CommandRiskLevel.blocked, r'\bmkfs(\.\w+)?\b'),
  _Rule.regex(
    'fork_bomb',
    CommandRiskLevel.blocked,
    r':\(\)\s*\{\s*:\|:&\s*\}\s*;\s*:',
  ),

  // --- Needs confirmation. ---
  _Rule(
    'rm_recursive_force',
    CommandRiskLevel.needsConfirm,
    _isRmRecursiveForce,
  ),
  // Every deletion needs a fresh decision, including non-recursive deletion
  // and commands embedded in wrappers, pipelines or compound shell input.
  _Rule.regex(
    'file_delete',
    CommandRiskLevel.needsConfirm,
    r'\b(rm|rmdir|unlink|shred|srm|del|delete|erase|rd|Remove-Item|Clear-RecycleBin)\b|\bfind\b[^;|]*\s-delete\b',
    caseSensitive: false,
  ),
  _Rule.regex(
    'destructive_cleanup',
    CommandRiskLevel.needsConfirm,
    r'\b(git\s+([^;|&]*\s)?(clean|reset|restore|checkout)\b|git\b[^;|&]*\b(branch|tag)\b[^;|&]*\s-[a-zA-Z]*d\b|(?:docker|podman)\b[^;|&]*\b(rm|rmi|prune)\b|destroy|flushall|flushdb|(?:drop|truncate)\s+(?:table|database|schema)\b)',
    caseSensitive: false,
  ),
  _Rule.regex(
    'recursive_script_delete',
    CommandRiskLevel.needsConfirm,
    r'\b(rmtree|removedirs|remove_all|rmdirSync)\s*\(|\b(?:rmSync|rm)\s*\([^;]*recursive\s*:\s*true',
  ),
  _Rule(
    'bulk_script_delete',
    CommandRiskLevel.needsConfirm,
    (command) =>
        (RegExp(
              r'\bos\s*\.\s*(?:remove|unlink)\s*\(|\b(?:\w+\s*\.\s*)?unlink(?:Sync)?\s*\(',
            ).hasMatch(command) ||
            (RegExp(r'\bfrom os import\b[^;]*\bremove\b').hasMatch(command) &&
                RegExp(r'\bremove\s*\(').hasMatch(command))) &&
        RegExp(
          r'\b(for|while|map|walk|glob|iglob|rglob|iterdir|listdir|forEach)\b',
        ).hasMatch(command),
  ),
  _Rule.regex(
    'destructive_file_operation',
    CommandRiskLevel.needsConfirm,
    r'\b(truncate|wipefs|blkdiscard|fdisk|sfdisk|parted)\b',
  ),
  _Rule.regex(
    'file_overwrite',
    CommandRiskLevel.needsConfirm,
    r'\b(truncate|wipefs|blkdiscard|fdisk|sfdisk|parted|mv|cp|tee)\b|\bsed\b[^;|&]*\s(?:-[a-zA-Z]*i|--in-place)\b',
  ),
  _Rule.regex(
    'system_power',
    CommandRiskLevel.needsConfirm,
    r'\b(shutdown|reboot|halt|poweroff)\b|\binit\s+[06]\b',
  ),
  _Rule(
    'recursive_perm_change_on_system_dir',
    CommandRiskLevel.needsConfirm,
    _isRecursivePermChangeOnSystemDir,
  ),
  _Rule.regex(
    'kill_all',
    CommandRiskLevel.needsConfirm,
    r'\bkill\s+(-9\s+-1|-1\s+-9)\b|\bkillall\b[^|;&]*\s-9\b',
  ),
  _Rule.regex(
    'pipe_remote_content_to_shell',
    CommandRiskLevel.needsConfirm,
    r'\b(curl|wget)\b[^|]*\|\s*(sudo\s+)?(sh|bash|zsh|dash|ksh|fish|python\d*|perl|ruby)\b',
  ),
  _Rule.regex('dd_general', CommandRiskLevel.needsConfirm, r'\bdd\b'),
  _Rule.regex(
    'eval_remote_content',
    CommandRiskLevel.needsConfirm,
    r'\beval\b[^|;&]*\$\(\s*(curl|wget)\b|>\([^)]*\)',
  ),
  _Rule.regex(
    'git_push_force',
    CommandRiskLevel.needsConfirm,
    r'\bgit\s+[^|;&]*\bpush\b[^|;&]*(--force\b|-f\b|--force-with-lease\b)',
  ),
  _Rule.regex(
    'overwrite_shell_config',
    CommandRiskLevel.needsConfirm,
    r'(^|[^>])>\s*(~?/[\w./-]*)?\.(bashrc|zshrc|bash_profile|bash_login|zprofile|profile)\b',
  ),
  _Rule.regex(
    'user_account_change',
    CommandRiskLevel.needsConfirm,
    r'\b(useradd|userdel|usermod|passwd)\b',
  ),
  _Rule.regex(
    'iptables_flush',
    CommandRiskLevel.needsConfirm,
    r'\biptables\b[^|;&]*\s-F\b',
  ),
  _Rule.regex(
    'systemctl_destructive',
    CommandRiskLevel.needsConfirm,
    r'\bsystemctl\s+[^|;&]*\b(stop|disable|mask)\b',
  ),
  _Rule.regex(
    'crontab_remove',
    CommandRiskLevel.needsConfirm,
    r'\bcrontab\s+-[\w-]*r\b',
  ),
  // Opaque evaluation cannot inherit bypass permission: quoted/escaped
  // executable names, variables, substitutions and scripts may hide deletion.
  _Rule.regex(
    'dynamic_execution',
    CommandRiskLevel.needsConfirm,
    r'[$`\\]|(?:^|[\s;&|()])(?:[^\s;&|()]*/)?(?:eval|exec|source|sh|bash|zsh|dash|ksh|fish|python\d*(?:\.\d+)?|perl|ruby|node|nodejs|php|lua|osascript|powershell|pwsh|cmd|sed|find)\b|(?:^|[;&|]\s*)\.(?:/|\s)|(?:^|[;&|]\s*)[\w./-]+\.(sh|py|pl|rb|js|ps1|bat|cmd)\b',
  ),
  _Rule.regex(
    'output_redirection',
    CommandRiskLevel.needsConfirm,
    r'(^|[^>])>(?![>&])\s*(?!/dev/null(?:\s|$))[^\s&]',
  ),
];

bool _isRmRecursiveForce(String command) {
  final match = RegExp(r'\brm\s+([^|;&]*)').firstMatch(command);
  if (match == null) {
    return false;
  }
  var recursive = false;
  var force = false;
  for (final flagMatch in RegExp(r'--?[\w-]+').allMatches(match.group(1)!)) {
    final flag = flagMatch.group(0)!;
    if (flag.startsWith('--')) {
      if (flag == '--recursive') {
        recursive = true;
      } else if (flag == '--force') {
        force = true;
      }
    } else {
      if (flag.contains('r') || flag.contains('R')) {
        recursive = true;
      }
      if (flag.contains('f')) {
        force = true;
      }
    }
  }
  return recursive && force;
}

bool _isRecursivePermChangeOnSystemDir(String command) {
  return RegExp(r'\b(?:chmod|chown)\s+([^|;&]*)')
      .allMatches(command)
      .any((match) => _hasRecursiveSystemPermissions(match.group(1)!));
}

bool _hasRecursiveSystemPermissions(String args) {
  if (!RegExp(r'(^|\s)-[\w-]*R[\w-]*(\s|$)').hasMatch(args)) {
    return false;
  }
  const systemDirs = [
    '/',
    '/etc',
    '/usr',
    '/bin',
    '/sbin',
    '/var',
    '/boot',
    '/lib',
    '/lib64',
    '/opt',
    '/System',
  ];
  for (final token in args.split(' ')) {
    if (token.isEmpty || token.startsWith('-')) {
      continue;
    }
    // Skip permission/mode arguments such as 755 or u+x.
    if (RegExp(r'^[0-7]{3,4}$').hasMatch(token) ||
        RegExp(r'^[ugoa]*[+=-][rwxXst]+$').hasMatch(token)) {
      continue;
    }
    for (final dir in systemDirs) {
      if (token == dir || (dir != '/' && token.startsWith('$dir/'))) {
        return true;
      }
    }
  }
  return false;
}
