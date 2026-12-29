import 'package:path/path.dart' as p;

import '../domain/command_risk.dart';
import 'system_credential_policy.dart';

/// Structural command and inline-script risk analyzer.
///
/// Tokenizes shell pipelines, redirections, wrappers (`sudo`, `env`, `nohup`,
/// `timeout`, `xargs`, `find -exec`), command substitutions, heredocs, and
/// nested script interpreters (`sh -c`, `python -c`, `node -e`, heredoc stdin)
/// so risk rules inspect executed commands and OS API calls rather than
/// raw substrings inside comments, prose, or unrelated language keywords.
class StructuredCommandRiskAnalyzer {
  const StructuredCommandRiskAnalyzer();

  static const int _maxRecursionDepth = 8;

  CommandRiskAssessment assess(
    String command, {
    required bool bypass,
    String? cwd,
  }) {
    final hit = _analyzeShell(
      command,
      originalCommand: command,
      bypass: bypass,
      cwd: cwd,
      depth: 0,
    );
    if (!bypass) {
      // Guarantee Standard mode is always at least as strict as Bypass mode.
      final bypassHit = _analyzeShell(
        command,
        originalCommand: command,
        bypass: true,
        cwd: cwd,
        depth: 0,
      );
      if (bypassHit != null && bypassHit.level == CommandRiskLevel.blocked) {
        return bypassHit;
      }
      if (hit == null || hit.level == CommandRiskLevel.safe) {
        if (bypassHit != null && bypassHit.level != CommandRiskLevel.safe) {
          return bypassHit;
        }
      } else if (bypassHit != null &&
          bypassHit.disconnectRisk &&
          !hit.disconnectRisk) {
        return CommandRiskAssessment(
          level: hit.level,
          matchedRule: hit.matchedRule,
          command: hit.command,
          disconnectRisk: true,
        );
      }
    }
    return hit ??
        CommandRiskAssessment(level: CommandRiskLevel.safe, command: command);
  }

  CommandRiskAssessment? _analyzeShell(
    String source, {
    required String originalCommand,
    required bool bypass,
    required String? cwd,
    required int depth,
  }) {
    if (depth > _maxRecursionDepth || source.trim().isEmpty) {
      return null;
    }
    if (_hasUnquotedForkBomb(source)) {
      return CommandRiskAssessment(
        level: CommandRiskLevel.blocked,
        matchedRule: 'fork_bomb',
        command: originalCommand,
      );
    }

    final parsed = _parseShell(source);
    CommandRiskAssessment? pendingConfirm;

    CommandRiskAssessment? merge(CommandRiskAssessment? candidate) {
      if (candidate == null || candidate.level == CommandRiskLevel.safe) {
        return null;
      }
      if (candidate.level == CommandRiskLevel.blocked) {
        return candidate;
      }
      pendingConfirm = _mergeConfirm(pendingConfirm, candidate);
      return null;
    }

    for (final nested in parsed.nestedShells) {
      final blocked = merge(
        _analyzeShell(
          nested,
          originalCommand: originalCommand,
          bypass: bypass,
          cwd: cwd,
          depth: depth + 1,
        ),
      );
      if (blocked != null) return blocked;
    }

    var currentDir = _normalizeCwd(cwd);
    var envVars = <String, String>{};
    var loopListVars = <String, List<String>>{};
    final dirStack = <String?>[];
    final envStack = <Map<String, String>>[];
    _ParsedShellCommand? previousPiped;

    for (final step in parsed.commands) {
      if (step.subshellEnter) {
        dirStack.add(currentDir);
        envStack.add(Map<String, String>.of(envVars));
        previousPiped = null;
        continue;
      }
      if (step.subshellExit) {
        if (dirStack.isNotEmpty) currentDir = dirStack.removeLast();
        if (envStack.isNotEmpty) envVars = envStack.removeLast();
        previousPiped = null;
        continue;
      }

      _recordShellAssignments(step.words, envVars, loopListVars);

      for (final expandedStep in _expandLoopVarSteps(
        step,
        envVars,
        loopListVars,
      )) {
        final blocked = merge(
          _analyzeStep(
            expandedStep,
            pipedFrom: previousPiped,
            originalCommand: originalCommand,
            bypass: bypass,
            cwd: currentDir,
            depth: depth,
          ),
        );
        if (blocked != null) return blocked;
      }

      if (!step.pipedToNext && previousPiped == null) {
        currentDir = _nextWorkingDirectory(step.words, currentDir, envVars);
      }
      previousPiped = step.pipedToNext ? step : null;
    }

    return pendingConfirm;
  }

  CommandRiskAssessment? _analyzeStep(
    _ParsedShellCommand step, {
    required _ParsedShellCommand? pipedFrom,
    required String originalCommand,
    required bool bypass,
    required String? cwd,
    required int depth,
  }) {
    CommandRiskAssessment? pendingConfirm;
    CommandRiskAssessment? merge(CommandRiskAssessment? candidate) {
      if (candidate == null || candidate.level == CommandRiskLevel.safe) {
        return null;
      }
      if (candidate.level == CommandRiskLevel.blocked) {
        return candidate;
      }
      pendingConfirm = _mergeConfirm(pendingConfirm, candidate);
      return null;
    }

    if (step.inputPaths.any((path) => isSystemCredentialPath(path, cwd: cwd))) {
      return _credentialBlock(originalCommand);
    }
    for (final redirect in step.outputRedirects) {
      final target = _resolvePath(redirect.path, cwd);
      if (isRawDiskDevicePath(target)) {
        return CommandRiskAssessment(
          level: CommandRiskLevel.blocked,
          matchedRule: 'redirect_to_disk_device',
          command: originalCommand,
        );
      }
      if (_isSysrqTriggerPath(target)) {
        merge(_confirm('system_power', originalCommand));
      } else if (!redirect.append && _isLockoutConfigOverwriteTarget(target)) {
        merge(_confirm('remote_access_lockout', originalCommand));
      } else if (!redirect.append && _isImmutableOsBinaryOrBootFile(target)) {
        merge(
          _confirm(
            'destructive_file_operation',
            originalCommand,
            disconnectRisk: _isRemoteAccessLockoutPath(target),
          ),
        );
      } else if (!bypass && _isShellStartupConfigPath(redirect.path)) {
        merge(_confirm('overwrite_shell_config', originalCommand));
      }
    }

    final unwrapped = _unwrapCommand(
      step.words,
      hasStdinScriptData:
          step.heredocs.isNotEmpty || step.hereStrings.isNotEmpty,
      originalCommand: originalCommand,
      bypass: bypass,
      cwd: cwd,
      depth: depth,
      onNestedAssessment: merge,
    );
    if (unwrapped.immediateBlocked != null) {
      return unwrapped.immediateBlocked;
    }
    final words = unwrapped.words;
    if (words.isEmpty) {
      return pendingConfirm;
    }

    final rawExecutable = words.first;
    final executable = _basename(rawExecutable);
    final lowerExec = executable.toLowerCase();
    final args = words.sublist(1);

    if (readsSystemCredentials(lowerExec, args, cwd: cwd)) {
      return _credentialBlock(originalCommand);
    }
    final placeholder = unwrapped.xargsPlaceholder;
    if (placeholder != null && pipedFrom != null) {
      final candidates = _extractPipedPathCandidates(pipedFrom);
      if (candidates.isNotEmpty) {
        // A large list must not cause a cross product of arguments and
        // input lines. Bind literal operands at the first insertion point.
        final index = args.indexOf(placeholder);
        final bound = index < 0
            ? [...args, ...candidates]
            : [...args.take(index), ...candidates, ...args.skip(index + 1)];
        if (readsSystemCredentials(lowerExec, bound, cwd: cwd)) {
          return _credentialBlock(originalCommand);
        }
      }
    }

    // Direct SysV init scripts (`/etc/init.d/ssh stop`, `/etc/init.d/networking stop`).
    if (rawExecutable.startsWith('/etc/init.d/') &&
        args.any((a) => a == 'stop' || a == 'disable')) {
      final lockout = _isCriticalConnectivityUnit(executable);
      if (!bypass) {
        merge(
          _confirm(
            'systemctl_destructive',
            originalCommand,
            disconnectRisk: lockout,
          ),
        );
      } else if (lockout) {
        merge(_confirm('remote_access_lockout', originalCommand));
      }
      return pendingConfirm;
    }

    // Nested shell evaluators (`sh -c`, `bash <<EOF`, `echo ... | sh`, `eval`, `su -c`).
    if (_shellInterpreters.contains(executable)) {
      final inline = _extractPosixShellInlineScript(args);
      if (inline != null) {
        final boundScript = _bindPosixInlinePositionalArgs(
          inline.script,
          inline.positionalArgs,
        );
        final blocked = merge(
          _analyzeShell(
            boundScript,
            originalCommand: originalCommand,
            bypass: bypass,
            cwd: cwd,
            depth: depth + 1,
          ),
        );
        if (blocked != null) return blocked;
      } else if (_readsScriptFromStdin(args)) {
        for (final stdinScript in _collectStdinTexts(step, pipedFrom)) {
          final blocked = merge(
            _analyzeShell(
              stdinScript,
              originalCommand: originalCommand,
              bypass: bypass,
              cwd: cwd,
              depth: depth + 1,
            ),
          );
          if (blocked != null) return blocked;
        }
      }
      return pendingConfirm;
    }

    if (executable == 'eval') {
      if (args.isNotEmpty) {
        final blocked = merge(
          _analyzeShell(
            args.join(' '),
            originalCommand: originalCommand,
            bypass: bypass,
            cwd: cwd,
            depth: depth + 1,
          ),
        );
        if (blocked != null) return blocked;
      }
      return pendingConfirm;
    }

    if (executable == 'su') {
      final script = _extractSuCommand(args);
      if (script != null) {
        final blocked = merge(
          _analyzeShell(
            script,
            originalCommand: originalCommand,
            bypass: bypass,
            cwd: cwd,
            depth: depth + 1,
          ),
        );
        if (blocked != null) return blocked;
      }
      return pendingConfirm;
    }

    // PowerShell / cmd wrappers (`pwsh -Command ...`, `cmd /c ...`).
    if (_powershellInterpreters.contains(lowerExec)) {
      final script = _extractPowerShellCommand(args);
      if (script != null) {
        final blocked = merge(
          _analyzePowerShell(
            script,
            originalCommand: originalCommand,
            bypass: bypass,
            cwd: cwd,
          ),
        );
        if (blocked != null) return blocked;
      }
      return pendingConfirm;
    }

    if (lowerExec == 'cmd' || lowerExec == 'cmd.exe') {
      final idx = args.indexWhere(
        (a) => a.toLowerCase() == '/c' || a.toLowerCase() == '/k',
      );
      if (idx != -1 && idx + 1 < args.length) {
        final blocked = merge(
          _analyzeCmdScript(
            args.sublist(idx + 1).join(' '),
            originalCommand: originalCommand,
            bypass: bypass,
            cwd: cwd,
          ),
        );
        if (blocked != null) return blocked;
      }
      return pendingConfirm;
    }

    // Script language interpreters (`python3 -c`, `python3 <<PY`, `node -e`, etc.).
    final scriptLanguage = _classifyScriptInterpreter(executable);
    if (scriptLanguage != null) {
      final scripts = _extractInterpreterScripts(
        scriptLanguage,
        args,
        step,
        pipedFrom,
      );
      for (final code in scripts) {
        final blocked = merge(
          _analyzeInlineScript(
            code,
            language: scriptLanguage,
            originalCommand: originalCommand,
            bypass: bypass,
            cwd: cwd,
            depth: depth + 1,
          ),
        );
        if (blocked != null) return blocked;
      }
      return pendingConfirm;
    }

    // Direct argv evaluation for concrete commands.
    final direct = _assessConcreteCommand(
      executable: executable,
      lowerExec: lowerExec,
      args: args,
      step: step,
      pipedFrom: pipedFrom,
      xargsPlaceholder: unwrapped.xargsPlaceholder,
      originalCommand: originalCommand,
      bypass: bypass,
      cwd: cwd,
      depth: depth,
    );
    final blocked = merge(direct);
    if (blocked != null) return blocked;

    return pendingConfirm;
  }

  _UnwrapResult _unwrapCommand(
    List<String> initialWords, {
    required bool hasStdinScriptData,
    required String originalCommand,
    required bool bypass,
    required String? cwd,
    required int depth,
    required CommandRiskAssessment? Function(CommandRiskAssessment?)
    onNestedAssessment,
  }) {
    var index = 0;
    final words = initialWords;
    String? xargsPlaceholder;

    while (index < words.length) {
      while (index < words.length && _isEnvAssignment(words[index])) {
        index++;
      }
      if (index >= words.length) {
        return const _UnwrapResult([]);
      }

      final head = words[index];
      if (_shellLeadingControlKeywords.contains(head)) {
        index++;
        continue;
      }
      if (head == 'for' || head == 'case' || head == 'select') {
        return const _UnwrapResult([]);
      }

      final exe = _basename(head);
      if (exe == 'sudo' || exe == 'doas') {
        index++;
        var listOrInfoOnly = false;
        var interactiveShellFlag = false;
        while (index < words.length) {
          final arg = words[index];
          if (arg == '--') {
            index++;
            break;
          }
          if (!arg.startsWith('-') || arg == '-') break;
          if (arg == '-V' ||
              arg == '--version' ||
              arg == '-l' ||
              arg == '--list') {
            listOrInfoOnly = true;
          }
          if (arg == '-i' ||
              arg == '--login' ||
              arg == '-s' ||
              arg == '--shell') {
            interactiveShellFlag = true;
          }
          if (exe == 'sudo' && _sudoFlagTakesNextArg(arg)) {
            index += 2;
          } else if (exe == 'doas' &&
              (arg == '-u' ||
                  arg == '-C' ||
                  (!arg.startsWith('--') &&
                      arg.length > 2 &&
                      (arg.endsWith('u') || arg.endsWith('C'))))) {
            index += 2;
          } else {
            index++;
          }
        }
        if (index >= words.length) {
          if (listOrInfoOnly) return const _UnwrapResult([]);
          if (interactiveShellFlag && hasStdinScriptData) {
            return const _UnwrapResult(['sh']);
          }
        }
        continue;
      }

      if (exe == 'env') {
        index++;
        while (index < words.length) {
          final arg = words[index];
          if (arg == '--') {
            index++;
            break;
          }
          if (_isEnvAssignment(arg)) {
            index++;
            continue;
          }
          if (arg == '-u' ||
              arg == '--unset' ||
              arg == '-C' ||
              arg == '--chdir' ||
              arg == '-P' ||
              arg == '--altpath') {
            index += 2;
            continue;
          }
          if (arg == '-S' || arg == '--split-string') {
            if (index + 1 < words.length) {
              final blocked = onNestedAssessment(
                _analyzeShell(
                  words[index + 1],
                  originalCommand: originalCommand,
                  bypass: bypass,
                  cwd: cwd,
                  depth: depth + 1,
                ),
              );
              if (blocked != null) {
                return _UnwrapResult(const [], immediateBlocked: blocked);
              }
            }
            return const _UnwrapResult([]);
          }
          if (arg.startsWith('--split-string=')) {
            final blocked = onNestedAssessment(
              _analyzeShell(
                arg.substring('--split-string='.length),
                originalCommand: originalCommand,
                bypass: bypass,
                cwd: cwd,
                depth: depth + 1,
              ),
            );
            if (blocked != null) {
              return _UnwrapResult(const [], immediateBlocked: blocked);
            }
            return const _UnwrapResult([]);
          }
          if (arg.startsWith('-') && arg != '-') {
            index++;
            continue;
          }
          break;
        }
        continue;
      }

      if (exe == 'command') {
        index++;
        var lookupOnly = false;
        while (index < words.length) {
          final arg = words[index];
          if (arg == '--') {
            index++;
            break;
          }
          if (!arg.startsWith('-') || arg == '-') break;
          if (arg.contains('v') || arg.contains('V')) {
            lookupOnly = true;
          }
          index++;
        }
        if (lookupOnly) {
          return const _UnwrapResult([]);
        }
        continue;
      }

      if (exe == 'builtin' ||
          exe == 'nohup' ||
          exe == 'setsid' ||
          exe == 'exec' ||
          exe == 'time') {
        index++;
        while (index < words.length && words[index].startsWith('-')) {
          final flag = words[index++];
          if (flag == '--') break;
          if (exe == 'exec' && flag == '-a') {
            index++;
          }
        }
        continue;
      }

      if (exe == 'nice') {
        index++;
        while (index < words.length) {
          final arg = words[index];
          if (arg == '--') {
            index++;
            break;
          }
          if (arg == '-n' || arg == '--adjustment') {
            index += 2;
          } else if (arg.startsWith('-') && arg.length > 1) {
            index++;
          } else {
            break;
          }
        }
        continue;
      }

      if (exe == 'ionice') {
        index++;
        while (index < words.length) {
          final arg = words[index];
          if (arg == '--') {
            index++;
            break;
          }
          if (arg == '-c' ||
              arg == '--class' ||
              arg == '-n' ||
              arg == '--classdata' ||
              arg == '-p' ||
              arg == '--pid') {
            index += 2;
          } else if (arg.startsWith('-')) {
            index++;
          } else {
            break;
          }
        }
        continue;
      }

      if (exe == 'timeout') {
        index++;
        while (index < words.length) {
          final arg = words[index];
          if (arg == '--') {
            index++;
            break;
          }
          if (arg == '-k' ||
              arg == '--kill-after' ||
              arg == '-s' ||
              arg == '--signal') {
            index += 2;
          } else if (arg.startsWith('-')) {
            index++;
          } else {
            break;
          }
        }
        if (index < words.length) {
          index++;
        }
        continue;
      }

      if (exe == 'stdbuf') {
        index++;
        while (index < words.length) {
          final arg = words[index];
          if (arg == '--') {
            index++;
            break;
          }
          if (arg == '-i' || arg == '-o' || arg == '-e') {
            index += 2;
          } else if (arg.startsWith('-')) {
            index++;
          } else {
            break;
          }
        }
        continue;
      }

      if (exe == 'xargs') {
        index++;
        xargsPlaceholder ??= '{}';
        while (index < words.length) {
          final arg = words[index];
          if (arg == '--') {
            index++;
            break;
          }
          if ((arg == '-I' || arg == '-J') && index + 1 < words.length) {
            xargsPlaceholder = words[index + 1];
            index += 2;
          } else if (arg.startsWith('-I') && arg.length > 2) {
            xargsPlaceholder = arg.substring(2);
            index++;
          } else if (arg.startsWith('--replace=')) {
            final val = arg.substring('--replace='.length);
            xargsPlaceholder = val.isEmpty ? '{}' : val;
            index++;
          } else if (_xargsValueFlags.contains(arg)) {
            index += 2;
          } else if (arg.startsWith('-') && arg != '-') {
            index++;
          } else {
            break;
          }
        }
        continue;
      }

      if (exe == 'uv' &&
          index + 1 < words.length &&
          words[index + 1] == 'run') {
        index += 2;
        while (index < words.length && words[index].startsWith('-')) {
          final flag = words[index++];
          if (flag == '--') break;
          if (_uvRunValueFlags.contains(flag)) {
            index++;
          }
        }
        continue;
      }

      break;
    }

    return _UnwrapResult(
      index < words.length ? words.sublist(index) : const [],
      xargsPlaceholder: xargsPlaceholder,
    );
  }

  CommandRiskAssessment? _assessConcreteCommand({
    required String executable,
    required String lowerExec,
    required List<String> args,
    required _ParsedShellCommand step,
    required _ParsedShellCommand? pipedFrom,
    required String? xargsPlaceholder,
    required String originalCommand,
    required bool bypass,
    required String? cwd,
    required int depth,
  }) {
    // --- 1. Hard blocks & `dd` ---
    if (executable == 'dd') {
      for (final arg in args) {
        if (arg.startsWith('of=')) {
          final rawTarget = arg.substring(3);
          final target = _resolvePath(rawTarget, cwd);
          if (isRawDiskDevicePath(target)) {
            return CommandRiskAssessment(
              level: CommandRiskLevel.blocked,
              matchedRule: 'dd_to_disk_device',
              command: originalCommand,
            );
          }
          if (_isSysrqTriggerPath(target)) {
            return _confirm('system_power', originalCommand);
          }
          if (_isLockoutConfigOverwriteTarget(target)) {
            return _confirm('remote_access_lockout', originalCommand);
          }
          if (_isImmutableOsBinaryOrBootFile(target) ||
              isCriticalSystemOrLockoutPath(
                rawTarget,
                recursive: false,
                cwd: cwd,
              )) {
            return _confirm(
              'destructive_file_operation',
              originalCommand,
              disconnectRisk: _isRemoteAccessLockoutPath(rawTarget, cwd: cwd),
            );
          }
        }
      }
      return null;
    }

    if (executable == 'mkfs' ||
        executable.startsWith('mkfs.') ||
        executable == 'mke2fs' ||
        executable == 'mkdosfs' ||
        executable == 'mkntfs' ||
        executable == 'newfs' ||
        executable.startsWith('newfs_')) {
      return CommandRiskAssessment(
        level: CommandRiskLevel.blocked,
        matchedRule: 'mkfs',
        command: originalCommand,
      );
    }

    // File writers & movers (`tee`, `cp`, `mv`, `install`, `sed -i`).
    final nonClobberCopy =
        executable == 'cp' && args.any((a) => a == '-n' || a == '--no-clobber');
    final writeTargets = _extractDestinationWriteTargets(executable, args);
    for (final rawTarget in writeTargets) {
      final target = _resolvePath(rawTarget, cwd);
      if (isRawDiskDevicePath(target)) {
        return CommandRiskAssessment(
          level: CommandRiskLevel.blocked,
          matchedRule: 'redirect_to_disk_device',
          command: originalCommand,
        );
      }
      if (_isSysrqTriggerPath(target)) {
        return _confirm('system_power', originalCommand);
      }
      if (!nonClobberCopy && _isLockoutConfigOverwriteTarget(target)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      if (!nonClobberCopy && _isImmutableOsBinaryOrBootFile(target)) {
        return _confirm(
          'destructive_file_operation',
          originalCommand,
          disconnectRisk: _isRemoteAccessLockoutPath(rawTarget, cwd: cwd),
        );
      }
      if (!bypass && _isShellStartupConfigPath(rawTarget)) {
        return _confirm('overwrite_shell_config', originalCommand);
      }
    }

    if (executable == 'mv') {
      for (final rawSource in _extractMvSourceOperands(args)) {
        if (_isCriticalSystemOrLockoutDeleteTarget(
          rawSource,
          recursive: true,
          cwd: cwd,
        )) {
          return _confirm(
            'system_root_delete',
            originalCommand,
            disconnectRisk: _isRemoteAccessLockoutPath(rawSource, cwd: cwd),
          );
        }
      }
    }

    if (executable == 'sed' && _sedIsInPlace(args)) {
      for (final rawTarget in _extractSedInPlaceTargets(args)) {
        final target = _resolvePath(rawTarget, cwd);
        if (isRawDiskDevicePath(target)) {
          return CommandRiskAssessment(
            level: CommandRiskLevel.blocked,
            matchedRule: 'redirect_to_disk_device',
            command: originalCommand,
          );
        }
        if (_isLockoutConfigOverwriteTarget(target)) {
          return _confirm('remote_access_lockout', originalCommand);
        }
        if (_isImmutableOsBinaryOrBootFile(target)) {
          return _confirm(
            'destructive_file_operation',
            originalCommand,
            disconnectRisk: _isRemoteAccessLockoutPath(rawTarget, cwd: cwd),
          );
        }
      }
    }

    // --- 2. Disk erasure / partitioning / storage pool destruction ---
    if (executable == 'blkdiscard') {
      if (!_hasOnlyHelpOrVersion(args)) {
        return _confirm('destructive_file_operation', originalCommand);
      }
      return null;
    }

    if (executable == 'wipefs') {
      if (!_hasOnlyHelpOrVersion(args) &&
          !args.contains('-n') &&
          !args.contains('--no-act') &&
          (!bypass || _wipefsMutates(args))) {
        return _confirm('destructive_file_operation', originalCommand);
      }
      return null;
    }

    if (executable == 'nvme') {
      final sub = _firstSubcommand(args);
      if (sub == 'format' || sub == 'sanitize' || sub == 'write-zeroes') {
        return _confirm('destructive_file_operation', originalCommand);
      }
      return null;
    }

    if (executable == 'hdparm' &&
        args.any((a) => a.startsWith('--security-erase'))) {
      return _confirm('destructive_file_operation', originalCommand);
    }

    if ({
      'fdisk',
      'sfdisk',
      'cfdisk',
      'parted',
      'gdisk',
      'sgdisk',
    }.contains(executable)) {
      if (!_isReadOnlyPartitionCommand(
        executable,
        args,
        hasPipedInput: pipedFrom != null,
      )) {
        return _confirm('destructive_file_operation', originalCommand);
      }
      return null;
    }

    if (executable == 'diskutil') {
      final lowered = args.map((a) => a.toLowerCase()).toList();
      if (lowered.any(_diskutilDestructiveVerbs.contains)) {
        return _confirm('destructive_file_operation', originalCommand);
      }
      return null;
    }

    if ({'pvremove', 'vgremove', 'lvremove'}.contains(executable) ||
        (executable == 'cryptsetup' &&
            args.any((a) => a.toLowerCase() == 'lukserase')) ||
        (executable == 'mdadm' && args.contains('--zero-superblock')) ||
        (executable == 'zpool' &&
            args.any((a) => a == 'destroy' || a == 'labelclear')) ||
        (executable == 'zfs' && args.contains('destroy')) ||
        (executable == 'efibootmgr' &&
            args.any((a) => a == '-B' || a == '--delete-bootnum'))) {
      return _confirm('destructive_file_operation', originalCommand);
    }

    // --- 3. `find` (-delete and -exec) ---
    if (executable == 'find') {
      return _assessFindCommand(
        args: args,
        originalCommand: originalCommand,
        bypass: bypass,
        cwd: cwd,
        depth: depth,
      );
    }

    // --- 4. Shell file deletion (`rm`, `rmdir`, `unlink`, `shred`, `srm`, `rsync --delete`) ---
    if (_posixDeleteExecutables.contains(executable) ||
        _windowsDeleteExecutables.contains(lowerExec)) {
      return _assessDeleteCommand(
        executable: executable,
        args: args,
        pipedFrom: pipedFrom,
        xargsPlaceholder: xargsPlaceholder,
        originalCommand: originalCommand,
        bypass: bypass,
        cwd: cwd,
      );
    }

    if (executable == 'rsync' &&
        args.any(
          (a) =>
              a == '--delete' ||
              a.startsWith('--delete-') ||
              a.startsWith('--delete=') ||
              a == '--del',
        )) {
      final operands = _nonOptionOperands(args);
      final destination = operands.length >= 2 ? operands.last : null;
      final disconnect =
          destination != null &&
          _isRemoteAccessLockoutPath(destination, cwd: cwd);
      if (!bypass) {
        return _confirm(
          'file_delete',
          originalCommand,
          disconnectRisk: disconnect,
        );
      }
      if (destination != null &&
          _isCriticalSystemOrLockoutDeleteTarget(
            destination,
            recursive: true,
            cwd: cwd,
          )) {
        return _confirm(
          'system_root_delete',
          originalCommand,
          disconnectRisk: disconnect,
        );
      }
      return null;
    }

    if (executable == 'truncate') {
      final targets = _extractTruncateTargets(args);
      final lockout = targets.any(
        (raw) =>
            _isLockoutConfigOverwriteTarget(_resolvePath(raw, cwd)) ||
            _isRemoteAccessLockoutPath(raw, cwd: cwd),
      );
      if (!bypass) {
        return _confirm(
          'destructive_file_operation',
          originalCommand,
          disconnectRisk: lockout,
        );
      }
      for (final raw in targets) {
        final resolved = _resolvePath(raw, cwd);
        if (_isLockoutConfigOverwriteTarget(resolved)) {
          return _confirm('remote_access_lockout', originalCommand);
        }
        if (isCriticalSystemOrLockoutPath(raw, recursive: false, cwd: cwd)) {
          return _confirm(
            lockout ? 'remote_access_lockout' : 'destructive_file_operation',
            originalCommand,
            disconnectRisk: lockout,
          );
        }
      }
      return null;
    }

    // --- 5. Permissions on system / SSH / home directories ---
    if ({'chmod', 'chown', 'chgrp'}.contains(executable)) {
      final permCheck = _assessPermissionChange(
        executable: executable,
        args: args,
        bypass: bypass,
        cwd: cwd,
      );
      if (permCheck.dangerous) {
        return _confirm(
          'recursive_perm_change_on_system_dir',
          originalCommand,
          disconnectRisk: permCheck.disconnectRisk,
        );
      }
      return null;
    }

    // --- 6. Host power / runlevel lockout (`shutdown`, `reboot`, `halt`, `poweroff`, `init 0/6`) ---
    if ({'shutdown', 'reboot', 'poweroff', 'halt'}.contains(executable)) {
      if (!args.contains('--help') && !args.contains('--version')) {
        return _confirm('system_power', originalCommand);
      }
      return null;
    }

    if ((executable == 'init' || executable == 'telinit') &&
        args.any((a) => a == '0' || a == '6')) {
      return _confirm('system_power', originalCommand);
    }

    // --- 7. Service & network & firewall lockout ---
    if (executable == 'systemctl') {
      return _assessSystemctl(
        args: args,
        originalCommand: originalCommand,
        bypass: bypass,
      );
    }

    if (executable == 'service') {
      return _assessServiceCommand(
        args: args,
        originalCommand: originalCommand,
        bypass: bypass,
      );
    }

    if (executable == 'launchctl') {
      if (_isLaunchctlSshLockout(args)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    if (executable == 'ip') {
      if (_isIpNetworkLockout(args)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    if (executable == 'ifconfig') {
      if (_isIfconfigLockout(args)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    if (executable == 'nmcli') {
      if (_isNmcliLockout(args)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    if (executable == 'networksetup') {
      if (_isNetworksetupLockout(args)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    if (executable == 'iptables' || executable == 'ip6tables') {
      if (args.contains('-F') || args.contains('--flush')) {
        return _confirm('iptables_flush', originalCommand);
      }
      if (_isIptablesDropLockout(args)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    if (executable == 'nft') {
      final joined = _nonOptionOperands(args).join(' ').trim();
      if (RegExp(r'^flush\s+ruleset\b').hasMatch(joined)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    if (executable == 'ufw') {
      if (_isUfwLockout(args)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    if (executable == 'firewall-cmd') {
      if (_isFirewallCmdLockout(args)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    // --- 8. Mass process kill & SSH/daemon kill ---
    if (executable == 'kill') {
      if (_killsAllOrInit(args)) {
        return _confirm('kill_all', originalCommand, disconnectRisk: true);
      }
      return null;
    }

    if (executable == 'killall' || executable == 'pkill') {
      if (_killsCriticalAccessDaemon(executable, args)) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      if (!bypass &&
          executable == 'killall' &&
          args.any((a) => a == '-9' || a == '-KILL' || a == '-SIGKILL')) {
        return _confirm('kill_all', originalCommand, disconnectRisk: false);
      }
      return null;
    }

    // --- 9. User account lockout / modification ---
    if ({
      'useradd',
      'userdel',
      'usermod',
      'passwd',
      'chsh',
    }.contains(executable)) {
      if (_isReadOnlyAccountQuery(executable, args)) {
        return null;
      }
      final lockout = _isAccountLockoutCommand(executable, args);
      if (!bypass && executable != 'chsh') {
        return _confirm(
          'user_account_change',
          originalCommand,
          disconnectRisk: lockout,
        );
      }
      if (lockout) {
        return _confirm('remote_access_lockout', originalCommand);
      }
      return null;
    }

    // --- 10. Standard-only broader rules (skipped in Bypass mode) ---
    if (bypass) {
      return null;
    }

    if (executable == 'crontab' &&
        args.any(
          (a) => a.startsWith('-') && !a.startsWith('--') && a.contains('r'),
        )) {
      return _confirm('crontab_remove', originalCommand);
    }

    if (executable == 'git') {
      return _assessStandardGit(args, originalCommand);
    }

    if (executable == 'docker' || executable == 'podman') {
      if (_isDestructiveContainerCommand(args)) {
        return _confirm('destructive_cleanup', originalCommand);
      }
      return null;
    }

    if (executable == 'kubectl' && _firstSubcommand(args) == 'delete') {
      return _confirm('destructive_cleanup', originalCommand);
    }

    if ((executable == 'terraform' || executable == 'tofu') &&
        _firstSubcommand(args) == 'destroy') {
      return _confirm('destructive_cleanup', originalCommand);
    }

    if (executable == 'redis-cli' || executable == 'valkey-cli') {
      final stdinTexts = _collectStdinTexts(step, pipedFrom);
      if (args.any(_isRedisFlushWord) ||
          stdinTexts.any(
            (s) => RegExp(
              r'\b(?:flushall|flushdb)\b',
              caseSensitive: false,
            ).hasMatch(s),
          )) {
        return _confirm('destructive_cleanup', originalCommand);
      }
      return null;
    }

    if (_sqlClientExecutables.contains(executable)) {
      final stdinTexts = _collectStdinTexts(step, pipedFrom);
      if (args.any(_containsDestructiveSql) ||
          stdinTexts.any(_containsDestructiveSql)) {
        return _confirm('destructive_cleanup', originalCommand);
      }
      return null;
    }

    return null;
  }

  CommandRiskAssessment? _assessFindCommand({
    required List<String> args,
    required String originalCommand,
    required bool bypass,
    required String? cwd,
    required int depth,
  }) {
    final parsedRoots = _extractFindRoots(args);
    final roots = parsedRoots.roots;

    CommandRiskAssessment? pendingConfirm;
    for (var j = parsedRoots.nextIndex; j < args.length; j++) {
      final token = args[j];
      if (token == '-delete') {
        final disconnect = roots.any(
          (root) => _isRemoteAccessLockoutPath(root, cwd: cwd),
        );
        if (!bypass) {
          pendingConfirm = _mergeConfirm(
            pendingConfirm,
            _confirm(
              'file_delete',
              originalCommand,
              disconnectRisk: disconnect,
            ),
          );
        } else if (roots.any(
          (root) => _isCriticalSystemOrLockoutDeleteTarget(
            root,
            recursive: true,
            cwd: cwd,
          ),
        )) {
          pendingConfirm = _mergeConfirm(
            pendingConfirm,
            _confirm(
              'system_root_delete',
              originalCommand,
              disconnectRisk: disconnect,
            ),
          );
        }
      } else if (token == '-exec' ||
          token == '-execdir' ||
          token == '-ok' ||
          token == '-okdir') {
        final execWords = <String>[];
        j++;
        while (j < args.length && args[j] != ';' && args[j] != '+') {
          execWords.add(args[j]);
          j++;
        }
        if (execWords.isNotEmpty) {
          for (final root in roots) {
            final concrete = [
              for (final w in execWords)
                w == '{}' ? root : w.replaceAll('{}', root),
            ];
            final nested = _analyzeStep(
              _ParsedShellCommand(
                words: concrete,
                outputRedirects: const [],
                heredocs: const [],
                hereStrings: const [],
                pipedToNext: false,
              ),
              pipedFrom: null,
              originalCommand: originalCommand,
              bypass: bypass,
              cwd: cwd,
              depth: depth + 1,
            );
            if (nested?.level == CommandRiskLevel.blocked) {
              return nested;
            }
            if (nested?.level == CommandRiskLevel.needsConfirm) {
              pendingConfirm = _mergeConfirm(pendingConfirm, nested!);
            }
          }
        }
      }
    }
    return pendingConfirm;
  }

  CommandRiskAssessment? _assessDeleteCommand({
    required String executable,
    required List<String> args,
    required _ParsedShellCommand? pipedFrom,
    required String? xargsPlaceholder,
    required String originalCommand,
    required bool bypass,
    required String? cwd,
  }) {
    var recursive = executable == 'rmdir';
    var force = false;
    var noPreserveRoot = false;
    final rawTargets = <String>[];
    var parseOptions = true;

    for (final arg in args) {
      if (parseOptions && arg == '--') {
        parseOptions = false;
        continue;
      }
      if (parseOptions && arg.startsWith('-') && arg != '-') {
        if (arg == '--no-preserve-root' ||
            arg.startsWith('--no-preserve-root=')) {
          noPreserveRoot = true;
        } else if (arg == '--recursive' || arg == '-Recurse') {
          recursive = true;
        } else if (arg == '--force' || arg == '-Force') {
          force = true;
        } else if (!arg.startsWith('--')) {
          if (arg.contains('r') || arg.contains('R')) recursive = true;
          if (arg.contains('f')) force = true;
        }
      } else {
        rawTargets.add(arg);
      }
    }

    final pipedCandidates = pipedFrom == null
        ? const <String>[]
        : _extractPipedPathCandidates(pipedFrom);
    final candidatePaths = <String>[];
    for (final target in rawTargets) {
      if (xargsPlaceholder != null &&
          pipedCandidates.isNotEmpty &&
          target.contains(xargsPlaceholder)) {
        for (final candidate in pipedCandidates) {
          candidatePaths.add(target.replaceAll(xargsPlaceholder, candidate));
        }
      } else {
        candidatePaths.add(target);
      }
    }
    if (rawTargets.isEmpty && pipedCandidates.isNotEmpty) {
      candidatePaths.addAll(pipedCandidates);
    }

    final disconnect =
        noPreserveRoot ||
        candidatePaths.any((t) => _isRemoteAccessLockoutPath(t, cwd: cwd));

    if (!bypass) {
      return _confirm(
        executable == 'rm' && recursive && force
            ? 'rm_recursive_force'
            : 'file_delete',
        originalCommand,
        disconnectRisk: disconnect,
      );
    }

    if (noPreserveRoot) {
      return _confirm(
        'system_root_delete',
        originalCommand,
        disconnectRisk: true,
      );
    }

    for (final target in candidatePaths) {
      if (_isCriticalSystemOrLockoutDeleteTarget(
        target,
        recursive: recursive,
        cwd: cwd,
      )) {
        return _confirm(
          'system_root_delete',
          originalCommand,
          disconnectRisk: disconnect,
        );
      }
    }

    return null;
  }

  CommandRiskAssessment? _analyzeInlineScript(
    String code, {
    required _ScriptLanguage language,
    required String originalCommand,
    required bool bypass,
    required String? cwd,
    required int depth,
  }) {
    if (depth > _maxRecursionDepth || code.trim().isEmpty) {
      return null;
    }

    final tokenized = _tokenizeScript(code, language);
    final tokens = tokenized.tokens;

    CommandRiskAssessment? pendingConfirm;
    CommandRiskAssessment? merge(CommandRiskAssessment? candidate) {
      if (candidate == null || candidate.level == CommandRiskLevel.safe) {
        return null;
      }
      if (candidate.level == CommandRiskLevel.blocked) {
        return candidate;
      }
      pendingConfirm = _mergeConfirm(pendingConfirm, candidate);
      return null;
    }

    // Ruby / Perl backtick literals (`` `cmd` ``) execute shell commands directly.
    for (final shellCmd in tokenized.shellBacktickCommands) {
      final blocked = merge(
        _analyzeShell(
          shellCmd,
          originalCommand: originalCommand,
          bypass: bypass,
          cwd: cwd,
          depth: depth + 1,
        ),
      );
      if (blocked != null) return blocked;
    }

    if (tokens.isEmpty) return pendingConfirm;

    final imports = _scanScriptImports(tokens);
    var hasIterationConstruct = false;
    var hasSingleFileDeleteCall = false;

    for (final token in tokens) {
      if (token.kind == _ScriptTokenKind.identifier &&
          _scriptIterationKeywords.contains(token.value)) {
        hasIterationConstruct = true;
        break;
      }
    }

    for (var i = 0; i < tokens.length; i++) {
      final call = _readScriptCallAt(tokens, i);
      if (call == null) continue;

      final name = call.qualifiedName;
      final leaf = call.leafName;

      if (_scriptReadsCredentials(call, cwd)) {
        return _credentialBlock(originalCommand);
      }

      // 1. Direct write / truncate / rename / move on raw block devices or lockout configs.
      final writeAssessment = _assessScriptWriteOrMove(
        call,
        originalCommand: originalCommand,
        cwd: cwd,
      );
      if (writeAssessment != null) {
        final blocked = merge(writeAssessment);
        if (blocked != null) return blocked;
      }

      // 2. Subprocess / shell execution (`os.system`, `subprocess.run`, `cp.exec`, etc.).
      if (_isSubprocessCall(name, leaf, imports)) {
        final extracted = _extractSubprocessCommand(call);
        if (extracted != null) {
          final blocked = merge(
            _analyzeShell(
              extracted,
              originalCommand: originalCommand,
              bypass: bypass,
              cwd: cwd,
              depth: depth + 1,
            ),
          );
          if (blocked != null) return blocked;
        }
        continue;
      }

      // 3. Process mass-kill (`os.kill(-1, 9)`, `process.kill(-1, ...)`).
      if ((name == 'os.kill' || name == 'process.kill') &&
          call.firstArgDisplaysNegativeOneOrInit) {
        merge(_confirm('kill_all', originalCommand, disconnectRisk: true));
        continue;
      }

      // 4. Recursive directory deletion APIs (`shutil.rmtree`, `fs.rmSync(..., {recursive: true})`, `FileUtils.rm_rf`, `Deno.removeSync`).
      if (_isScriptRecursiveDeleteCall(call)) {
        final target = call.targetPathLiteral ?? call.receiverPathLiteral;
        final disconnect =
            target != null && _isRemoteAccessLockoutPath(target, cwd: cwd);
        if (!bypass) {
          merge(
            _confirm(
              'recursive_script_delete',
              originalCommand,
              disconnectRisk: disconnect,
            ),
          );
        } else if (target != null &&
            _isCriticalSystemOrLockoutDeleteTarget(
              target,
              recursive: true,
              cwd: cwd,
            )) {
          merge(
            _confirm(
              'system_root_delete',
              originalCommand,
              disconnectRisk: disconnect,
            ),
          );
        }
        continue;
      }

      // 5. Single-file deletion APIs (`os.remove`, `Path(...).unlink()`, `fs.unlinkSync`, `fs.rmSync(p)`, `File.delete`).
      if (_isScriptSingleDeleteCall(
        call,
        hasFromOsImportRemove: imports.hasFromOsImportRemove,
      )) {
        hasSingleFileDeleteCall = true;
        final target = call.targetPathLiteral ?? call.receiverPathLiteral;
        final disconnect =
            target != null && _isRemoteAccessLockoutPath(target, cwd: cwd);
        final critical =
            target != null &&
            _isCriticalSystemOrLockoutDeleteTarget(
              target,
              recursive: false,
              cwd: cwd,
            );
        if (critical) {
          merge(
            _confirm(
              bypass ? 'system_root_delete' : 'file_delete',
              originalCommand,
              disconnectRisk: disconnect,
            ),
          );
        }
        continue;
      }

      // 6. Permission modification on root / critical system / SSH files in scripts.
      if (const {
            'os.chmod',
            'os.chown',
            'fs.chmod',
            'fs.chmodSync',
            'fs.chown',
            'fs.chownSync',
            'fsp.chmod',
            'fsPromises.chmod',
          }.contains(name) &&
          call.targetPathLiteral != null) {
        final raw = call.targetPathLiteral!;
        final resolved = _resolvePath(raw, cwd);
        if (_isSshCredentialPath(raw) ||
            _isSshCredentialPath(resolved) ||
            _isHomeRootShorthand(raw) ||
            _criticalDirectPermTargets.contains(resolved)) {
          merge(
            _confirm(
              'recursive_perm_change_on_system_dir',
              originalCommand,
              disconnectRisk: true,
            ),
          );
        }
      }
    }

    if (!bypass && hasSingleFileDeleteCall && hasIterationConstruct) {
      merge(_confirm('bulk_script_delete', originalCommand));
    }

    return pendingConfirm;
  }

  CommandRiskAssessment? _analyzePowerShell(
    String script, {
    required String originalCommand,
    required bool bypass,
    required String? cwd,
  }) {
    final parsed = _parseShell(script);
    if (parsed.readsSystemCredentialsAt(cwd)) {
      return _credentialBlock(originalCommand);
    }
    for (final step in parsed.commands) {
      if (step.words.isEmpty) continue;
      final head = step.words.first.toLowerCase();
      final args = step.words.sublist(1);
      if ({
        'remove-item',
        'ri',
        'rm',
        'rmdir',
        'del',
        'erase',
        'rd',
        'clear-recyclebin',
      }.contains(head)) {
        final res = _assessDeleteCommand(
          executable: head,
          args: args,
          pipedFrom: null,
          xargsPlaceholder: null,
          originalCommand: originalCommand,
          bypass: bypass,
          cwd: cwd,
        );
        if (res != null) return res;
      }
      if ({'stop-computer', 'restart-computer'}.contains(head)) {
        return _confirm('system_power', originalCommand);
      }
    }
    return null;
  }

  CommandRiskAssessment? _analyzeCmdScript(
    String script, {
    required String originalCommand,
    required bool bypass,
    required String? cwd,
  }) {
    final parsed = _parseShell(script);
    if (parsed.readsSystemCredentialsAt(cwd)) {
      return _credentialBlock(originalCommand);
    }
    for (final step in parsed.commands) {
      if (step.words.isEmpty) continue;
      final head = step.words.first.toLowerCase();
      final args = step.words.sublist(1);
      if ({'del', 'erase', 'rd', 'rmdir'}.contains(head)) {
        if (!bypass) {
          return _confirm('file_delete', originalCommand);
        }
      }
      if (head == 'shutdown' && !args.contains('/a')) {
        return _confirm('system_power', originalCommand);
      }
      if (head == 'format') {
        return CommandRiskAssessment(
          level: CommandRiskLevel.blocked,
          matchedRule: 'mkfs',
          command: originalCommand,
        );
      }
    }
    return null;
  }
}

CommandRiskAssessment _credentialBlock(String command) => CommandRiskAssessment(
  level: CommandRiskLevel.blocked,
  matchedRule: 'system_credential_read',
  command: command,
);

CommandRiskAssessment _confirm(
  String ruleId,
  String command, {
  bool? disconnectRisk,
}) => CommandRiskAssessment(
  level: CommandRiskLevel.needsConfirm,
  matchedRule: ruleId,
  command: command,
  disconnectRisk:
      disconnectRisk ??
      const {
        'system_power',
        'remote_access_lockout',
        'iptables_flush',
      }.contains(ruleId),
);

CommandRiskAssessment _mergeConfirm(
  CommandRiskAssessment? current,
  CommandRiskAssessment next,
) {
  if (current == null) return next;
  if (next.disconnectRisk && !current.disconnectRisk) {
    return CommandRiskAssessment(
      level: current.level,
      matchedRule: current.matchedRule,
      command: current.command,
      disconnectRisk: true,
    );
  }
  return current;
}

final RegExp _rawDiskDeviceRegex = RegExp(
  r'^/dev/(?:rdisk|disk|sd|nvme|vd|xvd|hd|mmcblk|dm-\d+|md\d+|mapper/(?!control$)[^/]+)',
);

bool isRawDiskDevicePath(String rawPath) {
  final trimmed = rawPath.trim();
  if (!trimmed.startsWith('/')) return false;
  return _rawDiskDeviceRegex.hasMatch(p.posix.normalize(trimmed));
}

bool _isSysrqTriggerPath(String normalizedPath) =>
    normalizedPath == '/proc/sysrq-trigger';

bool _isShellStartupConfigPath(String path) => RegExp(
  r'(?:^|/)\.(?:bashrc|zshrc|bash_profile|bash_login|zprofile|profile)$',
).hasMatch(path.trim());

bool _isHomeRootShorthand(String trimmed) => const {
  '~',
  '~/',
  '~/*',
  r'$HOME',
  r'$HOME/',
  r'$HOME/*',
  r'${HOME}',
  r'${HOME}/',
  r'${HOME}/*',
}.contains(trimmed);

bool _isExplicitUserHomeRoot(String normalizedPath) =>
    RegExp(r'^/(?:home|Users)/[^/]+$').hasMatch(normalizedPath);

bool _isImmutableOsBinaryOrBootFile(String normalizedPath) {
  if (!normalizedPath.startsWith('/')) return false;
  for (final dir in const [
    '/boot',
    '/bin',
    '/sbin',
    '/lib',
    '/lib32',
    '/lib64',
    '/usr/bin',
    '/usr/sbin',
    '/usr/lib',
    '/usr/lib64',
    '/System',
  ]) {
    if (normalizedPath == dir || p.posix.isWithin(dir, normalizedPath)) {
      return true;
    }
  }
  return false;
}

bool _isLockoutConfigOverwriteTarget(String rawOrResolvedPath) {
  final trimmed = rawOrResolvedPath.trim();
  if (trimmed.isEmpty) return false;
  if (_isSshCredentialPath(trimmed)) return true;
  if (!trimmed.startsWith('/')) return false;
  final norm = p.posix.normalize(trimmed);
  if (_isSshCredentialPath(norm)) return true;
  return norm == '/etc/passwd' ||
      norm == '/etc/shadow' ||
      norm == '/etc/group' ||
      norm == '/etc/sudoers' ||
      norm.startsWith('/etc/sudoers.d/') ||
      norm == '/etc/fstab' ||
      norm == '/etc/crypttab' ||
      norm == '/etc/ssh/sshd_config' ||
      norm.startsWith('/etc/ssh/sshd_config.d/') ||
      norm.startsWith('/etc/ssh/ssh_host_') ||
      norm.startsWith('/etc/pam.d/') ||
      norm == '/private/etc/passwd' ||
      norm == '/private/etc/sudoers' ||
      norm == '/private/etc/ssh/sshd_config';
}

bool _isSshCredentialPath(String path) {
  final trimmed = path.trim();
  if (trimmed.startsWith('/tmp/') ||
      trimmed.startsWith('/var/tmp/') ||
      trimmed.startsWith('/private/tmp/')) {
    return false;
  }
  if (trimmed == '.ssh' ||
      trimmed.startsWith('.ssh/') ||
      trimmed == '~/.ssh' ||
      trimmed.startsWith('~/.ssh/') ||
      trimmed == r'$HOME/.ssh' ||
      trimmed.startsWith(r'$HOME/.ssh/') ||
      trimmed == r'${HOME}/.ssh' ||
      trimmed.startsWith(r'${HOME}/.ssh/')) {
    return true;
  }
  final segments = trimmed.split('/').where((s) => s.isNotEmpty).toList();
  if (segments.contains('.ssh')) {
    return true;
  }
  return segments.isNotEmpty && segments.last == 'authorized_keys';
}

/// Public helper for evaluating whether deleting [rawPath] threatens OS boot,
/// core system binaries/libraries, user home trees, or remote SSH login.
bool isCriticalSystemOrLockoutPath(
  String rawPath, {
  required bool recursive,
  String? cwd,
}) => _isCriticalSystemOrLockoutDeleteTarget(
  rawPath,
  recursive: recursive,
  cwd: cwd,
);

bool _isCriticalSystemOrLockoutDeleteTarget(
  String rawPath, {
  required bool recursive,
  String? cwd,
}) {
  final trimmed = rawPath.trim();
  if (trimmed.isEmpty) return false;

  if (_isHomeRootShorthand(trimmed) || _isSshCredentialPath(trimmed)) {
    return true;
  }

  if (RegExp(r'^/+(?:\*.*|\{.*)?$').hasMatch(trimmed)) {
    return true;
  }

  var candidate = trimmed;
  if (!candidate.startsWith('/')) {
    if (cwd != null &&
        cwd.isNotEmpty &&
        !candidate.startsWith('~') &&
        !candidate.startsWith(r'$')) {
      candidate = p.posix.join(cwd, candidate);
      if (_isSshCredentialPath(candidate)) return true;
      if (!candidate.startsWith('/')) return false;
    } else {
      return false;
    }
  }

  final hadTrailingWildcard =
      candidate.endsWith('/*') || candidate.endsWith('/**');
  final stripped = hadTrailingWildcard
      ? candidate.replaceFirst(RegExp(r'/\*+$'), '')
      : candidate;
  final norm = p.posix.normalize(stripped.isEmpty ? '/' : stripped);

  if (norm == '/' ||
      _isSshCredentialPath(norm) ||
      _topLevelProtectedRoots.contains(norm) ||
      _isExplicitUserHomeRoot(norm)) {
    return true;
  }

  for (final tree in _immutableSystemTrees) {
    if (norm == tree || p.posix.isWithin(tree, norm)) {
      if (tree == '/dev' &&
          (p.posix.isWithin('/dev/shm', norm) ||
              p.posix.isWithin('/dev/mqueue', norm))) {
        return false;
      }
      return true;
    }
  }

  for (final etcRoot in const ['/etc', '/private/etc']) {
    if (p.posix.isWithin(etcRoot, norm)) {
      final rel = norm.substring(etcRoot.length + 1);
      final first = rel.split('/').first;
      if (_criticalEtcEntries.contains(first) ||
          first.startsWith('passwd') ||
          first.startsWith('shadow') ||
          first.startsWith('group') ||
          first.startsWith('gshadow') ||
          first.startsWith('sudoers') ||
          first.startsWith('ld.so') ||
          first.startsWith('pam.') ||
          first.startsWith('rc')) {
        return true;
      }
      if (rel.startsWith('sysconfig/network') ||
          rel.startsWith('systemd/system') ||
          rel.startsWith('systemd/network')) {
        return true;
      }
    }
  }

  for (final pkgDb in const [
    '/var/lib/dpkg',
    '/var/lib/rpm',
    '/var/lib/pacman',
    '/var/lib/systemd',
  ]) {
    if (norm == pkgDb || p.posix.isWithin(pkgDb, norm)) {
      return true;
    }
  }

  return false;
}

bool _isRemoteAccessLockoutPath(String rawPath, {String? cwd}) {
  final trimmed = rawPath.trim();
  if (trimmed.isEmpty) return false;
  if (_isSshCredentialPath(trimmed) || _isHomeRootShorthand(trimmed)) {
    return true;
  }
  if (RegExp(r'^/+(?:\*.*|\{.*)?$').hasMatch(trimmed)) {
    return true;
  }
  var candidate = trimmed;
  if (!candidate.startsWith('/')) {
    if (cwd != null &&
        cwd.isNotEmpty &&
        !candidate.startsWith('~') &&
        !candidate.startsWith(r'$')) {
      candidate = p.posix.join(cwd, candidate);
      if (_isSshCredentialPath(candidate)) return true;
      if (!candidate.startsWith('/')) return false;
    } else {
      return false;
    }
  }
  final stripped = (candidate.endsWith('/*') || candidate.endsWith('/**'))
      ? candidate.replaceFirst(RegExp(r'/\*+$'), '')
      : candidate;
  final norm = p.posix.normalize(stripped.isEmpty ? '/' : stripped);
  if (_isSshCredentialPath(norm) || _isExplicitUserHomeRoot(norm)) {
    return true;
  }
  if (const {
    '/',
    '/etc',
    '/usr',
    '/bin',
    '/sbin',
    '/lib',
    '/lib64',
    '/home',
    '/Users',
    '/root',
    '/private/etc',
  }.contains(norm)) {
    return true;
  }
  for (final dir in const [
    '/bin',
    '/sbin',
    '/lib',
    '/lib64',
    '/usr/bin',
    '/usr/sbin',
    '/usr/lib',
    '/usr/lib64',
  ]) {
    if (p.posix.isWithin(dir, norm)) return true;
  }
  for (final etcRoot in const ['/etc', '/private/etc']) {
    if (p.posix.isWithin(etcRoot, norm)) {
      final rel = norm.substring(etcRoot.length + 1);
      final first = rel.split('/').first;
      if (const {
            'ssh',
            'pam.d',
            'security',
            'network',
            'netplan',
            'NetworkManager',
            'resolv.conf',
          }.contains(first) ||
          first.startsWith('passwd') ||
          first.startsWith('shadow') ||
          first.startsWith('sudoers') ||
          first.startsWith('ld.so') ||
          rel.startsWith('sysconfig/network') ||
          rel.startsWith('systemd/network')) {
        return true;
      }
    }
  }
  return false;
}

const Set<String> _topLevelProtectedRoots = {
  '/',
  '/boot',
  '/etc',
  '/usr',
  '/usr/local',
  '/bin',
  '/sbin',
  '/lib',
  '/lib32',
  '/lib64',
  '/libx32',
  '/dev',
  '/proc',
  '/sys',
  '/var',
  '/home',
  '/Users',
  '/root',
  '/opt',
  '/srv',
  '/run',
  '/System',
  '/Library',
  '/Applications',
  '/private',
  '/private/etc',
  '/private/var',
};

const List<String> _immutableSystemTrees = [
  '/boot',
  '/bin',
  '/sbin',
  '/lib',
  '/lib32',
  '/lib64',
  '/libx32',
  '/usr/bin',
  '/usr/sbin',
  '/usr/lib',
  '/usr/lib32',
  '/usr/lib64',
  '/usr/libexec',
  '/System',
  '/proc',
  '/sys',
  '/dev',
];

const Set<String> _criticalEtcEntries = {
  'fstab',
  'crypttab',
  'ssh',
  'pam.d',
  'security',
  'network',
  'netplan',
  'NetworkManager',
  'resolv.conf',
  'hosts',
  'nsswitch.conf',
  'init.d',
  'login.defs',
};

const Set<String> _criticalDirectPermTargets = {
  '/',
  '/etc',
  '/etc/sudoers',
  '/etc/passwd',
  '/etc/shadow',
  '/etc/ssh',
  '/etc/ssh/sshd_config',
  '/usr',
  '/usr/bin',
  '/usr/bin/sudo',
  '/bin',
  '/sbin',
};

/// Checks for shell function fork bombs (`:(){ :|:& };:` or `f(){ f|f& }; f`)
/// only in unquoted shell syntax, ignoring quoted arguments, comments, and
/// non-shell heredoc data.
bool _hasUnquotedForkBomb(String source) {
  final skeleton = _extractUnquotedShellSkeleton(source)
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (skeleton.isEmpty) return false;
  if (RegExp(r':\s*\(\s*\)\s*\{\s*:\s*\|\s*:\s*&\s*\}[\s;]*:')
      .hasMatch(skeleton)) {
    return true;
  }
  return RegExp(
    r'\b([a-zA-Z_][a-zA-Z0-9_]*)\s*\(\s*\)\s*\{\s*\1\s*\|\s*\1\s*&[\s;]*\}[\s;]+\1(?:\s|$|[;&|])',
  ).hasMatch(skeleton);
}

String _extractUnquotedShellSkeleton(String source) {
  final out = StringBuffer();
  String? quote;
  var atWordBoundary = true;
  final pendingDelims = <({String delim, bool stripTabs})>[];
  var i = 0;

  while (i < source.length) {
    final c = source[i];
    if (quote == "'") {
      if (c == "'") quote = null;
      i++;
      continue;
    }
    if (c == r'\' && i + 1 < source.length) {
      i += 2;
      atWordBoundary = false;
      continue;
    }
    if (quote == '"') {
      if (c == '"') quote = null;
      i++;
      continue;
    }
    if (c == "'" || c == '"') {
      quote = c;
      out.write('Q');
      atWordBoundary = false;
      i++;
      continue;
    }
    if (c == '#' && atWordBoundary) {
      while (i < source.length && source[i] != '\n') {
        i++;
      }
      continue;
    }
    if (c == '<' &&
        i + 1 < source.length &&
        source[i + 1] == '<' &&
        (i + 2 >= source.length || source[i + 2] != '<')) {
      final stripTabs = i + 2 < source.length && source[i + 2] == '-';
      i += stripTabs ? 3 : 2;
      while (i < source.length && (source[i] == ' ' || source[i] == '\t')) {
        i++;
      }
      final delimBuf = StringBuffer();
      String? dQuote;
      while (i < source.length) {
        final dc = source[i];
        if (dQuote != null) {
          if (dc == dQuote) {
            dQuote = null;
          } else {
            delimBuf.write(dc);
          }
          i++;
          continue;
        }
        if (dc == "'" || dc == '"') {
          dQuote = dc;
          i++;
          continue;
        }
        if (dc == r'\' && i + 1 < source.length) {
          delimBuf.write(source[i + 1]);
          i += 2;
          continue;
        }
        if (' \t\r\n;|&<>()'.contains(dc)) break;
        delimBuf.write(dc);
        i++;
      }
      if (delimBuf.isNotEmpty) {
        pendingDelims.add((delim: delimBuf.toString(), stripTabs: stripTabs));
      }
      continue;
    }
    if (c == '\n') {
      out.write('\n');
      i++;
      if (pendingDelims.isNotEmpty) {
        for (final h in pendingDelims) {
          while (i < source.length) {
            final end = source.indexOf('\n', i);
            final raw = end == -1
                ? source.substring(i)
                : source.substring(i, end);
            i = end == -1 ? source.length : end + 1;
            final line = raw.endsWith('\r')
                ? raw.substring(0, raw.length - 1)
                : raw;
            final check = h.stripTabs
                ? line.replaceFirst(RegExp(r'^\t+'), '')
                : line;
            if (check == h.delim) break;
          }
        }
        pendingDelims.clear();
      }
      atWordBoundary = true;
      continue;
    }
    out.write(c);
    atWordBoundary = ' \t\r\n;|&()'.contains(c);
    i++;
  }
  return out.toString();
}

String? _normalizeCwd(String? cwd) {
  if (cwd == null) return null;
  final trimmed = cwd.trim();
  if (trimmed.isEmpty) return null;
  return p.posix.normalize(trimmed);
}

String _resolvePath(String rawPath, String? cwd) {
  final trimmed = rawPath.trim();
  if (trimmed.startsWith('/')) {
    return p.posix.normalize(trimmed);
  }
  if (cwd != null &&
      cwd.isNotEmpty &&
      trimmed.isNotEmpty &&
      !trimmed.startsWith('~') &&
      !trimmed.startsWith(r'$')) {
    return p.posix.normalize(p.posix.join(cwd, trimmed));
  }
  return trimmed;
}

void _recordShellAssignments(
  List<String> words,
  Map<String, String> envVars,
  Map<String, List<String>> loopListVars,
) {
  if (words.isEmpty) return;
  if (words.first == 'for' &&
      words.length >= 4 &&
      words[2] == 'in' &&
      RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*$').hasMatch(words[1])) {
    loopListVars[words[1]] = words.sublist(3);
    return;
  }
  var i = 0;
  if (words.first == 'export' ||
      words.first == 'local' ||
      words.first == 'readonly') {
    i = 1;
    while (i < words.length && words[i].startsWith('-')) {
      i++;
    }
  }
  while (i < words.length && _isEnvAssignment(words[i])) {
    final eq = words[i].indexOf('=');
    final name = words[i].substring(0, eq);
    final val = _expandSimpleVars(words[i].substring(eq + 1), envVars);
    envVars[name] = val;
    i++;
  }
}

String _expandSimpleVars(String word, Map<String, String> envVars) {
  if (!word.contains(r'$') || envVars.isEmpty) return word;
  return word.replaceAllMapped(
    RegExp(r'\$\{([a-zA-Z_][a-zA-Z0-9_]*)\}|\$([a-zA-Z_][a-zA-Z0-9_]*)'),
    (m) {
      final key = m.group(1) ?? m.group(2)!;
      if (key == 'HOME') return m.group(0)!;
      return envVars[key] ?? m.group(0)!;
    },
  );
}

List<_ParsedShellCommand> _expandLoopVarSteps(
  _ParsedShellCommand step,
  Map<String, String> envVars,
  Map<String, List<String>> loopListVars,
) {
  final baseWords = [for (final w in step.words) _expandSimpleVars(w, envVars)];
  final baseInputs = [
    for (final path in step.inputPaths) _expandSimpleVars(path, envVars),
  ];
  final baseRedirects = [
    for (final r in step.outputRedirects)
      _OutputRedirect(_expandSimpleVars(r.path, envVars), append: r.append),
  ];

  for (final entry in loopListVars.entries) {
    final pattern = RegExp(
      '\\\$\\{${RegExp.escape(entry.key)}\\}|\\\$${RegExp.escape(entry.key)}(?![a-zA-Z0-9_])',
    );
    if (baseWords.any(pattern.hasMatch) ||
        baseInputs.any(pattern.hasMatch) ||
        baseRedirects.any((r) => pattern.hasMatch(r.path))) {
      return [
        for (final item in entry.value.take(16))
          _ParsedShellCommand(
            words: [for (final w in baseWords) w.replaceAll(pattern, item)],
            inputPaths: [
              for (final path in baseInputs) path.replaceAll(pattern, item),
            ],
            outputRedirects: [
              for (final r in baseRedirects)
                _OutputRedirect(
                  r.path.replaceAll(pattern, item),
                  append: r.append,
                ),
            ],
            heredocs: step.heredocs,
            hereStrings: step.hereStrings,
            pipedToNext: step.pipedToNext,
          ),
      ];
    }
  }

  return [
    _ParsedShellCommand(
      words: baseWords,
      inputPaths: baseInputs,
      outputRedirects: baseRedirects,
      heredocs: step.heredocs,
      hereStrings: step.hereStrings,
      pipedToNext: step.pipedToNext,
    ),
  ];
}

String? _nextWorkingDirectory(
  List<String> words,
  String? currentDir,
  Map<String, String> envVars,
) {
  if (words.isEmpty || words.first != 'cd') return currentDir;
  final operands = _nonOptionOperands(words.sublist(1));
  if (operands.isEmpty) return '~';
  final target = _expandSimpleVars(operands.first, envVars);
  if (target == '-') return null;
  if (target == '~' || target == r'$HOME' || target == r'${HOME}') {
    return '~';
  }
  if (target.startsWith('~/') ||
      target.startsWith(r'$HOME/') ||
      target.startsWith(r'${HOME}/')) {
    return target;
  }
  if (target.contains(r'$')) return null;
  if (target.startsWith('/')) {
    return p.posix.normalize(target);
  }
  if (currentDir != null) {
    return p.posix.normalize(p.posix.join(currentDir, target));
  }
  return target;
}

String _basename(String executable) {
  final slash = executable.lastIndexOf('/');
  return slash == -1 ? executable : executable.substring(slash + 1);
}

bool _isEnvAssignment(String word) =>
    RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*=').hasMatch(word);

const Set<String> _shellLeadingControlKeywords = {
  'if',
  'then',
  'elif',
  'else',
  'fi',
  'while',
  'until',
  'do',
  'done',
  'esac',
  '!',
  '{',
  '}',
};

const Set<String> _shellInterpreters = {
  'sh',
  'bash',
  'zsh',
  'dash',
  'ksh',
  'fish',
  'ash',
  'csh',
  'tcsh',
};

const Set<String> _powershellInterpreters = {
  'pwsh',
  'pwsh.exe',
  'powershell',
  'powershell.exe',
};

const Set<String> _posixDeleteExecutables = {
  'rm',
  'rmdir',
  'unlink',
  'shred',
  'srm',
};

const Set<String> _windowsDeleteExecutables = {
  'del',
  'delete',
  'erase',
  'rd',
  'remove-item',
  'clear-recyclebin',
};

bool _sudoFlagTakesNextArg(String flag) {
  if (const {
    '-C',
    '--close-from',
    '-D',
    '--chdir',
    '-g',
    '--group',
    '-h',
    '--host',
    '-p',
    '--prompt',
    '-R',
    '--chroot',
    '-r',
    '--role',
    '-T',
    '--command-timeout',
    '-t',
    '--type',
    '-U',
    '--other-user',
    '-u',
    '--user',
  }.contains(flag)) {
    return true;
  }
  if (!flag.startsWith('--') && flag.startsWith('-') && flag.length > 2) {
    // Combined short options such as `-Eu root`, `-nu root`, `-Hu root`: only
    // when the trailing char is a value-taking short option (`-u root`), not `-uroot`.
    final body = flag.substring(1);
    const noArgShortFlags = 'AbEeHiKklnPSsVv';
    final prefix = body.substring(0, body.length - 1);
    final last = body[body.length - 1];
    if (prefix.split('').every(noArgShortFlags.contains) &&
        'CDghpRrTtUu'.contains(last)) {
      return true;
    }
  }
  return false;
}

const Set<String> _xargsValueFlags = {
  '-a',
  '--arg-file',
  '-d',
  '--delimiter',
  '-E',
  '-L',
  '--max-lines',
  '-n',
  '--max-args',
  '-P',
  '--max-procs',
  '-s',
  '--max-chars',
};

const Set<String> _uvRunValueFlags = {
  '-p',
  '--python',
  '--with',
  '--directory',
  '--project',
  '--env-file',
};

const Set<String> _diskutilDestructiveVerbs = {
  'erasedisk',
  'erasevolume',
  'partitiondisk',
  'zerodisk',
  'randomdisk',
  'secureerase',
  'deletecontainer',
  'deletevolume',
};

const Set<String> _criticalAccessDaemons = {
  'sshd',
  'ssh',
  'systemd',
  'init',
  'NetworkManager',
  'systemd-networkd',
  'tailscaled',
  'cloudflared',
};

const Set<String> _sqlClientExecutables = {
  'mysql',
  'mariadb',
  'psql',
  'sqlite3',
  'sqlcmd',
  'clickhouse-client',
};

enum _ScriptLanguage { python, javascript, rubyOrPerl }

_ScriptLanguage? _classifyScriptInterpreter(String executable) {
  if (RegExp(r'^(?:python|python[23](?:\.\d+)?|pypy3?)$')
      .hasMatch(executable)) {
    return _ScriptLanguage.python;
  }
  if (const {
    'node',
    'nodejs',
    'bun',
    'deno',
    'tsx',
    'ts-node',
  }.contains(executable)) {
    return _ScriptLanguage.javascript;
  }
  if (executable == 'perl' || executable == 'ruby') {
    return _ScriptLanguage.rubyOrPerl;
  }
  return null;
}

List<String> _extractInterpreterScripts(
  _ScriptLanguage language,
  List<String> args,
  _ParsedShellCommand step,
  _ParsedShellCommand? pipedFrom,
) {
  final scripts = <String>[];
  switch (language) {
    case _ScriptLanguage.python:
      var i = 0;
      var sawFileOrModule = false;
      while (i < args.length) {
        final arg = args[i];
        if (arg == '-c' && i + 1 < args.length) {
          scripts.add(args[i + 1]);
          return scripts;
        }
        if (arg.startsWith('-') && !arg.startsWith('--') && arg.length > 1) {
          final cIdx = arg.indexOf('c', 1);
          if (cIdx != -1) {
            if (cIdx < arg.length - 1) {
              scripts.add(arg.substring(cIdx + 1));
              return scripts;
            } else if (i + 1 < args.length) {
              scripts.add(args[i + 1]);
              return scripts;
            }
          }
        }
        if (arg == '-m' && i + 1 < args.length) {
          sawFileOrModule = true;
          break;
        }
        if (arg == '-W' || arg == '-X' || arg == '--check-hash-based-pycs') {
          i += 2;
          continue;
        }
        if (arg == '-') break;
        if (!arg.startsWith('-')) {
          sawFileOrModule = true;
          break;
        }
        i++;
      }
      if (!sawFileOrModule) {
        scripts.addAll(_collectStdinTexts(step, pipedFrom));
      }
    case _ScriptLanguage.javascript:
      var sawFile = false;
      for (var i = 0; i < args.length; i++) {
        final arg = args[i];
        if ((arg == '-e' ||
                arg == '--eval' ||
                arg == '-p' ||
                arg == '--print' ||
                (i == 0 && arg == 'eval')) &&
            i + 1 < args.length) {
          scripts.add(args[i + 1]);
          return scripts;
        }
        if (arg.startsWith('--eval=')) {
          scripts.add(arg.substring('--eval='.length));
          return scripts;
        }
        if (arg.startsWith('--print=')) {
          scripts.add(arg.substring('--print='.length));
          return scripts;
        }
        if (!arg.startsWith('--') &&
            (arg.startsWith('-e') || arg.startsWith('-p')) &&
            arg.length > 2) {
          scripts.add(arg.substring(2));
          return scripts;
        }
        if (arg == '-r' ||
            arg == '--require' ||
            arg == '--import' ||
            arg == '--input-type' ||
            arg == '-C' ||
            arg == '--conditions') {
          i++;
          continue;
        }
        if (arg == '-') break;
        if (!arg.startsWith('-')) {
          sawFile = true;
          break;
        }
      }
      if (!sawFile) {
        scripts.addAll(_collectStdinTexts(step, pipedFrom));
      }
    case _ScriptLanguage.rubyOrPerl:
      var sawFile = false;
      for (var i = 0; i < args.length; i++) {
        final arg = args[i];
        if ((arg == '-e' || arg == '-E') && i + 1 < args.length) {
          scripts.add(args[++i]);
          continue;
        }
        if (!arg.startsWith('--') &&
            (arg.startsWith('-e') || arg.startsWith('-E')) &&
            arg.length > 2) {
          scripts.add(arg.substring(2));
          continue;
        }
        if (arg == '-') break;
        if (!arg.startsWith('-')) {
          sawFile = true;
          break;
        }
      }
      if (scripts.isEmpty && !sawFile) {
        scripts.addAll(_collectStdinTexts(step, pipedFrom));
      }
  }
  return scripts;
}

({String script, List<String> positionalArgs})? _extractPosixShellInlineScript(
  List<String> args,
) {
  var hasCommandFlag = false;
  var i = 0;
  while (i < args.length) {
    final arg = args[i];
    if (arg == '--') {
      i++;
      break;
    }
    if (arg == '-o' ||
        arg == '+o' ||
        arg == '-O' ||
        arg == '+O' ||
        arg == '--rcfile' ||
        arg == '--init-file') {
      i += 2;
      continue;
    }
    if (arg == '-c' || arg == '--command') {
      hasCommandFlag = true;
      i++;
      continue;
    }
    if (arg.startsWith('--command=')) {
      return (
        script: arg.substring('--command='.length),
        positionalArgs: i + 1 < args.length ? args.sublist(i + 1) : const [],
      );
    }
    if (arg.startsWith('-') && !arg.startsWith('--') && arg.length > 1) {
      if (arg.contains('c')) {
        hasCommandFlag = true;
      }
      if (arg.endsWith('o') || arg.endsWith('O')) {
        i += 2;
        continue;
      }
      i++;
      continue;
    }
    if (arg.startsWith('+') && arg.length > 1) {
      if (arg.endsWith('o') || arg.endsWith('O')) {
        i += 2;
      } else {
        i++;
      }
      continue;
    }
    break;
  }
  if (hasCommandFlag && i < args.length) {
    return (
      script: args[i],
      positionalArgs: i + 1 < args.length ? args.sublist(i + 1) : const [],
    );
  }
  return null;
}

String _bindPosixInlinePositionalArgs(
  String script,
  List<String> positionalArgs,
) {
  if (positionalArgs.isEmpty || !script.contains(r'$')) return script;
  var bound = script;
  // In `sh -c 'rm -rf "$1"' _ /etc`, positionalArgs[0] is `$0` and [1..] are `$1..` (`$@`).
  bound = bound.replaceAll(r'"$0"', _shellQuoteWord(positionalArgs[0]));
  bound = bound.replaceAll(r'$0', _shellQuoteWord(positionalArgs[0]));
  if (positionalArgs.length >= 2) {
    final dollarAt = positionalArgs.skip(1).map(_shellQuoteWord).join(' ');
    bound = bound
        .replaceAll(r'"$@"', dollarAt)
        .replaceAll(r'$@', dollarAt)
        .replaceAll(r'"$*"', dollarAt)
        .replaceAll(r'$*', dollarAt);
    for (var k = 1; k < positionalArgs.length && k <= 9; k++) {
      final quoted = _shellQuoteWord(positionalArgs[k]);
      bound = bound
          .replaceAll('"\${$k}"', quoted)
          .replaceAll('\${$k}', quoted)
          .replaceAll('"\$$k"', quoted)
          .replaceAll(
            RegExp(
              '\\\$'
              '$k(?![0-9])',
            ),
            quoted,
          );
    }
  }
  return bound;
}

bool _readsScriptFromStdin(List<String> args) {
  var i = 0;
  while (i < args.length) {
    final arg = args[i];
    if (arg == '--') {
      i++;
      break;
    }
    if (arg == '-o' ||
        arg == '+o' ||
        arg == '-O' ||
        arg == '+O' ||
        arg == '--rcfile' ||
        arg == '--init-file') {
      i += 2;
      continue;
    }
    if (arg == '-s') return true;
    if (arg.startsWith('-') && arg != '-') {
      i++;
      continue;
    }
    return arg == '-';
  }
  return true;
}

List<String> _collectStdinTexts(
  _ParsedShellCommand step,
  _ParsedShellCommand? pipedFrom,
) {
  final texts = <String>[...step.heredocs, ...step.hereStrings];
  if (pipedFrom != null) {
    final upstreamWords = _stripSimpleCommandPrefixes(pipedFrom.words);
    if (upstreamWords.isNotEmpty) {
      final producer = _basename(upstreamWords.first);
      if (producer == 'echo') {
        var start = 1;
        while (start < upstreamWords.length &&
            const {
              '-n',
              '-e',
              '-E',
              '-ne',
              '-en',
            }.contains(upstreamWords[start])) {
          start++;
        }
        if (start < upstreamWords.length) {
          texts.add(upstreamWords.sublist(start).join(' '));
        }
      } else if (producer == 'printf' && upstreamWords.length >= 2) {
        var start = 1;
        if (upstreamWords[start] == '--') start++;
        if (start < upstreamWords.length) {
          texts.add(upstreamWords.sublist(start).join(' '));
        }
      } else if (producer == 'cat' || producer == 'tee') {
        texts.addAll(pipedFrom.heredocs);
        texts.addAll(pipedFrom.hereStrings);
      }
    }
  }
  return texts;
}

List<String> _stripSimpleCommandPrefixes(List<String> words) {
  var i = 0;
  while (i < words.length) {
    if (_isEnvAssignment(words[i]) ||
        _shellLeadingControlKeywords.contains(words[i])) {
      i++;
      continue;
    }
    final exe = _basename(words[i]);
    if (exe == 'sudo' || exe == 'env' || exe == 'command' || exe == 'nohup') {
      i++;
      while (i < words.length && words[i].startsWith('-')) {
        if (exe == 'sudo' && _sudoFlagTakesNextArg(words[i])) {
          i += 2;
        } else {
          i++;
        }
      }
      continue;
    }
    break;
  }
  return i < words.length ? words.sublist(i) : const [];
}

({List<String> roots, int nextIndex}) _extractFindRoots(List<String> args) {
  final roots = <String>[];
  var i = 0;
  while (i < args.length) {
    final token = args[i];
    if (const {'-H', '-L', '-P', '-E', '-X', '-s', '-x'}.contains(token)) {
      i++;
      continue;
    }
    if (token == '-D' || token == '-O') {
      i += 2;
      continue;
    }
    if (token.startsWith('-O') && token.length > 2) {
      i++;
      continue;
    }
    if (token.startsWith('-') || token == '!' || token == '(') {
      break;
    }
    roots.add(token);
    i++;
  }
  if (roots.isEmpty) {
    roots.add('.');
  }
  return (roots: roots, nextIndex: i);
}

List<String> _extractPipedPathCandidates(_ParsedShellCommand pipedFrom) {
  final upstreamWords = _stripSimpleCommandPrefixes(pipedFrom.words);
  if (upstreamWords.isEmpty) return const [];
  final producer = _basename(upstreamWords.first);
  final args = upstreamWords.sublist(1);
  if (producer == 'echo' || producer == 'printf') {
    return _nonOptionOperands(args);
  }
  if (producer == 'find') {
    return _extractFindRoots(args).roots;
  }
  return const [];
}

String? _extractSuCommand(List<String> args) {
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if ((arg == '-c' || arg == '--command' || arg == '--session-command') &&
        i + 1 < args.length) {
      return args[i + 1];
    }
    if (!arg.startsWith('--') &&
        arg.startsWith('-') &&
        arg.length > 1 &&
        arg.contains('c')) {
      final cIdx = arg.indexOf('c', 1);
      if (cIdx < arg.length - 1) {
        return arg.substring(cIdx + 1);
      }
      if (i + 1 < args.length) {
        return args[i + 1];
      }
    }
    if (arg.startsWith('--command=')) {
      return arg.substring('--command='.length);
    }
    if (arg.startsWith('--session-command=')) {
      return arg.substring('--session-command='.length);
    }
  }
  return null;
}

String? _extractPowerShellCommand(List<String> args) {
  for (var i = 0; i < args.length; i++) {
    final lower = args[i].toLowerCase();
    if ((lower == '-command' || lower == '-c') && i + 1 < args.length) {
      return args.sublist(i + 1).join(' ');
    }
  }
  return args.where((a) => !a.startsWith('-')).join(' ');
}

List<String> _extractDestinationWriteTargets(
  String executable,
  List<String> args,
) {
  if (executable == 'tee') {
    return _nonOptionOperands(args);
  }
  if (executable == 'cp' || executable == 'mv' || executable == 'install') {
    for (var i = 0; i < args.length; i++) {
      final arg = args[i];
      if ((arg == '-t' || arg == '--target-directory') && i + 1 < args.length) {
        return [args[i + 1]];
      }
      if (arg.startsWith('--target-directory=')) {
        return [arg.substring('--target-directory='.length)];
      }
    }
    final operands = _nonOptionOperands(args);
    return operands.length >= 2 ? [operands.last] : const [];
  }
  if (executable == 'truncate') {
    return _extractTruncateTargets(args);
  }
  return const [];
}

List<String> _extractMvSourceOperands(List<String> args) {
  String? targetDir;
  final operands = <String>[];
  var parseOptions = true;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (parseOptions && arg == '--') {
      parseOptions = false;
      continue;
    }
    if (parseOptions &&
        (arg == '-t' || arg == '--target-directory') &&
        i + 1 < args.length) {
      targetDir = args[++i];
      continue;
    }
    if (parseOptions && arg.startsWith('--target-directory=')) {
      targetDir = arg.substring('--target-directory='.length);
      continue;
    }
    if (parseOptions && arg.startsWith('-') && arg != '-') {
      continue;
    }
    operands.add(arg);
  }
  if (targetDir != null) return operands;
  return operands.length >= 2
      ? operands.sublist(0, operands.length - 1)
      : const [];
}

bool _sedIsInPlace(List<String> args) {
  for (final arg in args) {
    if (arg == '--') break;
    if (arg == '-i' ||
        arg.startsWith('--in-place') ||
        (arg.startsWith('-') && !arg.startsWith('--') && arg.contains('i'))) {
      return true;
    }
  }
  return false;
}

List<String> _extractSedInPlaceTargets(List<String> args) {
  final positional = <String>[];
  var hasExplicitScript = false;
  var parseOptions = true;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (parseOptions && arg == '--') {
      parseOptions = false;
      continue;
    }
    if (parseOptions && (arg == '-e' || arg == '-f')) {
      hasExplicitScript = true;
      i++;
      continue;
    }
    if (parseOptions &&
        (arg.startsWith('--expression=') || arg.startsWith('--file='))) {
      hasExplicitScript = true;
      continue;
    }
    if (parseOptions && arg.startsWith('-') && arg != '-') {
      continue;
    }
    positional.add(arg);
  }
  if (hasExplicitScript) return positional;
  return positional.length >= 2 ? positional.sublist(1) : const [];
}

List<String> _extractTruncateTargets(List<String> args) {
  final targets = <String>[];
  var parseOptions = true;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (parseOptions && arg == '--') {
      parseOptions = false;
      continue;
    }
    if (parseOptions &&
        (arg == '-s' ||
            arg == '--size' ||
            arg == '-r' ||
            arg == '--reference')) {
      i++;
      continue;
    }
    if (parseOptions && arg.startsWith('-')) {
      continue;
    }
    targets.add(arg);
  }
  return targets;
}

List<String> _nonOptionOperands(List<String> args) {
  final operands = <String>[];
  var parseOptions = true;
  for (final arg in args) {
    if (parseOptions && arg == '--') {
      parseOptions = false;
      continue;
    }
    if (parseOptions && arg.startsWith('-') && arg != '-') {
      continue;
    }
    operands.add(arg);
  }
  return operands;
}

bool _hasOnlyHelpOrVersion(List<String> args) =>
    args.isNotEmpty &&
    args.every(
      (a) =>
          a == '-h' ||
          a == '--help' ||
          a == '-v' ||
          a == '-V' ||
          a == '--version',
    );

bool _wipefsMutates(List<String> args) => args.any(
  (a) =>
      a == '-a' ||
      a == '--all' ||
      a == '-o' ||
      a == '--offset' ||
      a.startsWith('--offset=') ||
      a == '-f' ||
      a == '--force',
);

bool _isReadOnlyPartitionCommand(
  String executable,
  List<String> args, {
  required bool hasPipedInput,
}) {
  if (_hasOnlyHelpOrVersion(args)) return true;
  if (executable == 'fdisk' || executable == 'sfdisk') {
    if (hasPipedInput) return false;
    return args.any(
      (a) =>
          a == '-l' ||
          a == '--list' ||
          a == '--list-free' ||
          a == '-s' ||
          a == '--show-size' ||
          a == '-d' ||
          a == '--dump' ||
          a == '-V' ||
          a == '--verify',
    );
  }
  if (executable == 'sgdisk') {
    final mutating = args.any(
      (a) =>
          a == '-Z' ||
          a == '--zap-all' ||
          a == '-z' ||
          a == '--zap' ||
          a == '-o' ||
          a == '--clear' ||
          a == '-n' ||
          a.startsWith('--new') ||
          a == '-d' ||
          a.startsWith('--delete') ||
          a == '-g' ||
          a == '--mbrtogpt',
    );
    return !mutating &&
        args.any(
          (a) => a == '-p' || a == '--print' || a == '-v' || a == '--verify',
        );
  }
  if (executable == 'parted') {
    if (args.contains('-l') || args.contains('--list')) {
      return true;
    }
    final operands = _nonOptionOperands(args);
    if (operands.length >= 2) {
      final verbs = operands.sublist(1);
      return verbs.every(
        (v) =>
            v == 'print' ||
            v == 'p' ||
            v == 'free' ||
            v == 'unit' ||
            v == 'B' ||
            v == 'MB' ||
            v == 'GB' ||
            v == 'GiB' ||
            v == 'MiB' ||
            v == 's',
      );
    }
    return false;
  }
  return false;
}

({bool dangerous, bool disconnectRisk}) _assessPermissionChange({
  required String executable,
  required List<String> args,
  required bool bypass,
  required String? cwd,
}) {
  var recursive = false;
  final tokens = <String>[];
  var parseOptions = true;
  for (final arg in args) {
    if (parseOptions && arg == '--') {
      parseOptions = false;
      continue;
    }
    if (parseOptions && arg.startsWith('-') && arg != '-') {
      if (arg == '--recursive' ||
          (!arg.startsWith('--') && arg.contains('R'))) {
        recursive = true;
      }
      continue;
    }
    tokens.add(arg);
  }

  final paths = <String>[];
  for (var i = 0; i < tokens.length; i++) {
    final token = tokens[i];
    if (i == 0) {
      if (executable == 'chmod' &&
          (RegExp(r'^[0-7]{3,4}$').hasMatch(token) ||
              RegExp(r'^[ugoa]*[+=-][rwxXstugo,+-]+$').hasMatch(token))) {
        continue;
      }
      if ((executable == 'chown' || executable == 'chgrp') &&
          tokens.length >= 2 &&
          !token.startsWith('/') &&
          !token.startsWith('~') &&
          !token.startsWith(r'$') &&
          !token.startsWith('.')) {
        continue;
      }
    }
    paths.add(token);
  }

  var dangerous = false;
  var disconnect = false;

  for (final raw in paths) {
    final trimmed = raw.trim();
    if (_isSshCredentialPath(trimmed) || _isHomeRootShorthand(trimmed)) {
      return (dangerous: true, disconnectRisk: true);
    }
    final resolved = _resolvePath(trimmed, cwd);
    if (_isSshCredentialPath(resolved) || _isHomeRootShorthand(resolved)) {
      return (dangerous: true, disconnectRisk: true);
    }
    if (!resolved.startsWith('/')) continue;

    if (_criticalDirectPermTargets.contains(resolved) ||
        _isExplicitUserHomeRoot(resolved)) {
      return (dangerous: true, disconnectRisk: true);
    }

    final hitsLockoutPath = _isRemoteAccessLockoutPath(resolved);

    if (!bypass) {
      if (!recursive) continue;
      if (resolved == '/home' || resolved == '/Users' || resolved == '/root') {
        return (dangerous: true, disconnectRisk: true);
      }
      const standardSystemDirs = [
        '/',
        '/etc',
        '/usr',
        '/bin',
        '/sbin',
        '/var',
        '/boot',
        '/lib',
        '/lib32',
        '/lib64',
        '/opt',
        '/System',
        '/Library',
        '/private',
        '/dev',
        '/proc',
        '/sys',
      ];
      for (final dir in standardSystemDirs) {
        if (resolved == dir ||
            (dir != '/' && p.posix.isWithin(dir, resolved))) {
          dangerous = true;
          if (hitsLockoutPath) disconnect = true;
        }
      }
      continue;
    }

    if (recursive) {
      if (const {
        '/',
        '/etc',
        '/usr',
        '/var',
        '/root',
        '/home',
        '/Users',
        '/Library',
        '/private',
        '/private/etc',
      }.contains(resolved)) {
        dangerous = true;
        if (hitsLockoutPath) disconnect = true;
      }
      for (final tree in _immutableSystemTrees) {
        if (resolved == tree || p.posix.isWithin(tree, resolved)) {
          dangerous = true;
          if (hitsLockoutPath) disconnect = true;
        }
      }
      if (p.posix.isWithin('/etc', resolved) &&
          (resolved.startsWith('/etc/ssh') ||
              resolved.startsWith('/etc/sudoers') ||
              resolved.startsWith('/etc/pam.d'))) {
        return (dangerous: true, disconnectRisk: true);
      }
    }
  }
  return (dangerous: dangerous, disconnectRisk: disconnect);
}

CommandRiskAssessment? _assessSystemctl({
  required List<String> args,
  required String originalCommand,
  required bool bypass,
}) {
  final positional = <String>[];
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--') {
      positional.addAll(args.sublist(i + 1));
      break;
    }
    if (const {
      '-H',
      '--host',
      '-M',
      '--machine',
      '-t',
      '--type',
      '--state',
      '-p',
      '--property',
      '-n',
      '--lines',
      '-o',
      '--output',
      '--root',
      '-s',
      '--signal',
      '--kill-who',
    }.contains(arg)) {
      i++;
      continue;
    }
    if (arg.startsWith('-')) continue;
    positional.add(arg);
  }
  if (positional.isEmpty) return null;
  final action = positional.first;
  final units = positional.sublist(1);

  if (const {
    'poweroff',
    'reboot',
    'halt',
    'kexec',
    'suspend',
    'hibernate',
    'hybrid-sleep',
    'suspend-then-hibernate',
    'rescue',
    'emergency',
  }.contains(action)) {
    return _confirm('system_power', originalCommand);
  }

  if (action == 'isolate' &&
      units.any(
        (u) =>
            u.startsWith('rescue') ||
            u.startsWith('emergency') ||
            u.startsWith('poweroff') ||
            u.startsWith('reboot') ||
            u.startsWith('halt'),
      )) {
    return _confirm('system_power', originalCommand);
  }

  if (const {'stop', 'disable', 'mask', 'kill'}.contains(action)) {
    final lockout = units.any(_isCriticalConnectivityUnit);
    if (!bypass && action != 'kill') {
      return _confirm(
        'systemctl_destructive',
        originalCommand,
        disconnectRisk: lockout,
      );
    }
    if (lockout) {
      return _confirm('remote_access_lockout', originalCommand);
    }
  }
  return null;
}

bool _isCriticalConnectivityUnit(String unit) {
  final stripped = unit.replaceFirst(
    RegExp(r'\.(?:service|socket|target)$'),
    '',
  );
  return const {
        'ssh',
        'sshd',
        'networking',
        'network',
        'NetworkManager',
        'systemd-networkd',
        'wpa_supplicant',
        'netplan',
        'tailscaled',
        'cloudflared',
        'zerotier-one',
      }.contains(stripped) ||
      stripped.startsWith('wg-quick@') ||
      stripped.startsWith('sshd@');
}

CommandRiskAssessment? _assessServiceCommand({
  required List<String> args,
  required String originalCommand,
  required bool bypass,
}) {
  final positional = _nonOptionOperands(args);
  if (positional.length < 2) return null;
  final unit = positional[0];
  final action = positional[1];
  if (action == 'stop' || action == 'disable') {
    final lockout = _isCriticalConnectivityUnit(unit);
    if (!bypass) {
      return _confirm(
        'systemctl_destructive',
        originalCommand,
        disconnectRisk: lockout,
      );
    }
    if (lockout) {
      return _confirm('remote_access_lockout', originalCommand);
    }
  }
  return null;
}

bool _isLaunchctlSshLockout(List<String> args) {
  final positional = _nonOptionOperands(args);
  if (positional.length < 2) return false;
  final action = positional.first;
  if (!const {'unload', 'bootout', 'disable', 'stop'}.contains(action)) {
    return false;
  }
  return positional
      .skip(1)
      .any((a) => a.contains('sshd') || a.contains('com.openssh.sshd'));
}

bool _isIpNetworkLockout(List<String> args) {
  final positional = <String>[];
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (const {
      '-n',
      '-netns',
      '--netns',
      '-f',
      '-family',
      '--family',
      '-rc',
      '-rcvbuf',
      '-b',
      '-batch',
      '-l',
      '-loops',
    }.contains(arg)) {
      i++;
      continue;
    }
    if (arg.startsWith('-')) continue;
    positional.add(arg);
  }
  if (positional.length < 2) return false;
  final obj = positional[0];
  final action = positional[1];

  if (obj == 'link' || obj == 'l') {
    final rest = positional.sublist(2);
    if (action == 'set') {
      if (!rest.contains('down')) return false;
      final devIdx = rest.indexOf('dev');
      final iface = devIdx != -1 && devIdx + 1 < rest.length
          ? rest[devIdx + 1]
          : rest.first;
      return !_isEphemeralVirtualInterface(iface);
    }
    if ((action == 'del' || action == 'delete') && rest.isNotEmpty) {
      final devIdx = rest.indexOf('dev');
      final iface = devIdx != -1 && devIdx + 1 < rest.length
          ? rest[devIdx + 1]
          : rest.first;
      return !_isEphemeralVirtualInterface(iface);
    }
  }

  if (obj == 'route' || obj == 'r') {
    if (action == 'flush') return true;
    if ((action == 'del' || action == 'delete') &&
        positional.contains('default')) {
      return true;
    }
  }

  if (obj == 'addr' || obj == 'address' || obj == 'a') {
    if (action == 'flush' || action == 'del' || action == 'delete') {
      final devIdx = positional.indexOf('dev');
      final iface = devIdx != -1 && devIdx + 1 < positional.length
          ? positional[devIdx + 1]
          : null;
      return iface == null || !_isEphemeralVirtualInterface(iface);
    }
  }
  return false;
}

bool _isIfconfigLockout(List<String> args) {
  final positional = _nonOptionOperands(args);
  if (positional.length < 2) return false;
  return positional.contains('down') &&
      !_isEphemeralVirtualInterface(positional.first);
}

bool _isEphemeralVirtualInterface(String iface) =>
    iface.startsWith('docker') ||
    iface.startsWith('veth') ||
    iface.startsWith('br-') ||
    iface.startsWith('virbr') ||
    iface.startsWith('cni');

bool _isNmcliLockout(List<String> args) {
  final positional = _nonOptionOperands(args)
      .map((a) => a.toLowerCase())
      .toList();
  if (positional.length < 2) return false;
  if ((positional[0] == 'networking' || positional[0] == 'n') &&
      positional[1] == 'off') {
    return true;
  }
  if ((positional[0] == 'radio' || positional[0] == 'r') &&
      positional.contains('off')) {
    return true;
  }
  if ((positional[0] == 'connection' ||
          positional[0] == 'con' ||
          positional[0] == 'c') &&
      (positional[1] == 'down' || positional[1] == 'delete')) {
    return true;
  }
  return false;
}

bool _isNetworksetupLockout(List<String> args) {
  final lowered = args.map((a) => a.toLowerCase()).toList();
  return (lowered.contains('-setairportpower') ||
          lowered.contains('-setnetworkserviceenabled')) &&
      lowered.last == 'off';
}

bool _isIptablesDropLockout(List<String> args) {
  for (var i = 0; i < args.length - 2; i++) {
    if ((args[i] == '-P' || args[i] == '--policy') &&
        (args[i + 1] == 'INPUT' || args[i + 1] == 'OUTPUT') &&
        (args[i + 2] == 'DROP' || args[i + 2] == 'REJECT')) {
      return true;
    }
  }
  // Catch `iptables -A/-I INPUT [-p tcp --dport 22] -j DROP/REJECT` or unconditional INPUT/OUTPUT drop.
  var targetsInputOrOutput = false;
  var dropsOrRejects = false;
  var targetsSshPort = false;
  var hasNarrowFilter = false;
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    if ((a == '-A' || a == '-I' || a == '--append' || a == '--insert') &&
        i + 1 < args.length &&
        (args[i + 1] == 'INPUT' || args[i + 1] == 'OUTPUT')) {
      targetsInputOrOutput = true;
    } else if ((a == '-j' || a == '--jump') &&
        i + 1 < args.length &&
        (args[i + 1] == 'DROP' || args[i + 1] == 'REJECT')) {
      dropsOrRejects = true;
    } else if ((a == '--dport' || a == '--destination-port') &&
        i + 1 < args.length) {
      final port = args[i + 1].toLowerCase();
      if (port == '22' || port == 'ssh') {
        targetsSshPort = true;
      } else {
        hasNarrowFilter = true;
      }
    } else if (a == '-s' ||
        a == '--source' ||
        a == '-d' ||
        a == '--destination' ||
        a == '--sport') {
      hasNarrowFilter = true;
    }
  }
  return targetsInputOrOutput &&
      dropsOrRejects &&
      (targetsSshPort || !hasNarrowFilter);
}

bool _isUfwLockout(List<String> args) {
  final positional = _nonOptionOperands(args)
      .map((a) => a.toLowerCase())
      .toList();
  if (positional.isEmpty) return false;
  if (positional.first == 'disable' || positional.first == 'reset') {
    return true;
  }
  if (positional.length >= 2 &&
      positional[0] == 'default' &&
      (positional[1] == 'deny' || positional[1] == 'reject')) {
    return true;
  }
  if (positional.length >= 2 &&
      (positional[0] == 'deny' ||
          positional[0] == 'reject' ||
          positional[0] == 'delete') &&
      positional.any(
        (a) => a == 'ssh' || a == 'openssh' || a == '22' || a == '22/tcp',
      )) {
    return true;
  }
  return false;
}

bool _isFirewallCmdLockout(List<String> args) => args.any(
  (a) =>
      a == '--panic-on' ||
      a == '--remove-service=ssh' ||
      a == '--remove-port=22/tcp',
);

bool _killsAllOrInit(List<String> args) {
  var isZeroSignalCheck = false;
  var skipSignalValue = false;
  var targetsAllOrInit = false;
  for (var i = 0; i < args.length; i++) {
    if (skipSignalValue) {
      if (args[i] == '0') isZeroSignalCheck = true;
      skipSignalValue = false;
      continue;
    }
    final arg = args[i];
    if (arg == '-0' || arg == '--signal=0') {
      isZeroSignalCheck = true;
      continue;
    }
    if (arg == '-s' || arg == '-n' || arg == '--signal') {
      skipSignalValue = true;
      continue;
    }
    if (arg == '-1' || arg == '1') {
      targetsAllOrInit = true;
    }
  }
  return !isZeroSignalCheck && targetsAllOrInit;
}

bool _killsCriticalAccessDaemon(String executable, List<String> args) {
  final fullCommandMatch =
      executable == 'pkill' &&
      args.any(
        (a) =>
            a == '--full' ||
            (a.startsWith('-') && !a.startsWith('--') && a.contains('f')),
      );
  final targets = _killallTargets(args);
  for (final target in targets) {
    if (_criticalAccessDaemons.contains(target)) return true;
    if (fullCommandMatch) {
      final parts = target.split(RegExp(r'[\s:/]+')).where((s) => s.isNotEmpty);
      if (parts.any(_criticalAccessDaemons.contains)) return true;
    }
  }
  return false;
}

List<String> _killallTargets(List<String> args) {
  final targets = <String>[];
  var parseOptions = true;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (parseOptions && arg == '--') {
      parseOptions = false;
      continue;
    }
    if (parseOptions &&
        const {
          '-s',
          '--signal',
          '-u',
          '--user',
          '-o',
          '--older-than',
          '-y',
          '--younger-than',
          '-g',
          '--process-group',
          '-P',
          '--parent',
          '-G',
          '--group',
          '-U',
          '--uid',
          '-t',
          '--terminal',
          '-F',
          '--pidfile',
        }.contains(arg)) {
      i++;
      continue;
    }
    if (parseOptions && arg.startsWith('-')) {
      continue;
    }
    targets.add(_basename(arg));
  }
  return targets;
}

bool _isReadOnlyAccountQuery(String executable, List<String> args) =>
    executable == 'passwd' &&
    args.any((a) => a == '-S' || a == '--status' || a == '-Sa' || a == '--all');

bool _isAccountLockoutCommand(String executable, List<String> args) {
  if (executable == 'userdel') return true;
  if (executable == 'passwd') {
    if (_isReadOnlyAccountQuery(executable, args)) return false;
    return args.contains('-l') ||
        args.contains('--lock') ||
        args.contains('-d') ||
        args.contains('--delete') ||
        args.contains('root');
  }
  if (executable == 'usermod') {
    if (args.contains('-L') || args.contains('--lock')) return true;
    for (var i = 0; i < args.length - 1; i++) {
      if ((args[i] == '-s' || args[i] == '--shell') &&
          (args[i + 1].endsWith('/nologin') ||
              args[i + 1].endsWith('/false'))) {
        return true;
      }
    }
  }
  if (executable == 'chsh') {
    for (var i = 0; i < args.length - 1; i++) {
      if ((args[i] == '-s' || args[i] == '--shell') &&
          (args[i + 1].endsWith('/nologin') ||
              args[i + 1].endsWith('/false'))) {
        return true;
      }
    }
  }
  return false;
}

CommandRiskAssessment? _assessStandardGit(
  List<String> args,
  String originalCommand,
) {
  var i = 0;
  while (i < args.length) {
    final arg = args[i];
    if (const {
      '-C',
      '-c',
      '--git-dir',
      '--work-tree',
      '--namespace',
      '--super-prefix',
      '--config-env',
    }.contains(arg)) {
      i += 2;
      continue;
    }
    if (arg.startsWith('-')) {
      i++;
      continue;
    }
    break;
  }
  if (i >= args.length) return null;
  final sub = args[i];
  final subArgs = args.sublist(i + 1);

  if (sub == 'push' &&
      subArgs.any(
        (a) =>
            a == '--force' ||
            a == '--force-with-lease' ||
            a.startsWith('--force-with-lease=') ||
            (a.startsWith('-') && !a.startsWith('--') && a.contains('f')) ||
            (!a.startsWith('-') && a.startsWith('+') && a.length > 1),
      )) {
    return _confirm('git_push_force', originalCommand);
  }

  if (sub == 'clean' || sub == 'reset') {
    return _confirm('destructive_cleanup', originalCommand);
  }

  if (sub == 'stash' &&
      subArgs.isNotEmpty &&
      (subArgs.first == 'drop' || subArgs.first == 'clear')) {
    return _confirm('destructive_cleanup', originalCommand);
  }

  if (sub == 'switch' &&
      subArgs.any(
        (a) =>
            a == '--discard-changes' ||
            a == '--force' ||
            a == '--force-create' ||
            (a.startsWith('-') &&
                !a.startsWith('--') &&
                (a.contains('f') || a.contains('C'))),
      )) {
    return _confirm('destructive_cleanup', originalCommand);
  }

  if (sub == 'restore') {
    final stagedOnly =
        subArgs.contains('--staged') &&
        !subArgs.any(
          (w) =>
              w == '--worktree' ||
              (w.startsWith('-') && !w.startsWith('--') && w.contains('W')),
        );
    return stagedOnly ? null : _confirm('destructive_cleanup', originalCommand);
  }

  if (sub == 'checkout') {
    final createsBranch =
        subArgs.isNotEmpty &&
        subArgs.first == '-b' &&
        subArgs.length >= 2 &&
        subArgs.length <= 3 &&
        subArgs.skip(1).every((w) => !w.startsWith('-'));
    return createsBranch
        ? null
        : _confirm('destructive_cleanup', originalCommand);
  }

  if ((sub == 'branch' || sub == 'tag') &&
      subArgs.any(
        (a) =>
            a == '--delete' ||
            (a.startsWith('-') &&
                !a.startsWith('--') &&
                (a.contains('d') || a.contains('D'))),
      )) {
    return _confirm('destructive_cleanup', originalCommand);
  }

  return null;
}

bool _isDestructiveContainerCommand(List<String> args) {
  final positional = <String>[];
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (const {
      '-H',
      '--host',
      '--context',
      '-c',
      '--config',
      '-l',
      '--log-level',
    }.contains(arg)) {
      i++;
      continue;
    }
    if (arg.startsWith('-')) continue;
    positional.add(arg);
    if (positional.length >= 2) break;
  }
  if (positional.isEmpty) return false;
  final first = positional.first;
  if (first == 'rm' || first == 'rmi' || first == 'prune') return true;
  if (positional.length >= 2) {
    final second = positional[1];
    if (const {
          'system',
          'container',
          'image',
          'volume',
          'network',
          'builder',
          'buildx',
        }.contains(first) &&
        (second == 'rm' || second == 'prune' || second == 'rmi')) {
      return true;
    }
    if (first == 'compose' && second == 'down' && args.contains('-v')) {
      return true;
    }
  }
  return false;
}

String? _firstSubcommand(List<String> args) {
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (const {
      '-n',
      '--namespace',
      '--context',
      '--kubeconfig',
      '-chdir',
    }.contains(arg)) {
      i++;
      continue;
    }
    if (arg.startsWith('-')) continue;
    return arg;
  }
  return null;
}

bool _isRedisFlushWord(String arg) {
  final lower = arg.toLowerCase();
  return lower == 'flushall' || lower == 'flushdb';
}

bool _containsDestructiveSql(String arg) => RegExp(
  r'\b(?:(?:drop|truncate)\s+(?:table|database|schema)|delete\s+from)\b',
  caseSensitive: false,
).hasMatch(arg);

// ---------------------------------------------------------------------------
// Tolerant POSIX shell lexer
// ---------------------------------------------------------------------------

class _OutputRedirect {
  const _OutputRedirect(this.path, {required this.append});
  final String path;
  final bool append;
}

class _ParsedShellCommand {
  const _ParsedShellCommand({
    required this.words,
    required this.outputRedirects,
    this.inputPaths = const [],
    required this.heredocs,
    required this.hereStrings,
    required this.pipedToNext,
  }) : subshellEnter = false,
       subshellExit = false;

  const _ParsedShellCommand.subshellBoundary({required bool enter})
    : words = const [],
      outputRedirects = const [],
      inputPaths = const [],
      heredocs = const [],
      hereStrings = const [],
      pipedToNext = false,
      subshellEnter = enter,
      subshellExit = !enter;

  final List<String> words;
  final List<_OutputRedirect> outputRedirects;
  final List<String> inputPaths;
  final List<String> heredocs;
  final List<String> hereStrings;
  final bool pipedToNext;
  final bool subshellEnter;
  final bool subshellExit;
}

class _ParsedShellProgram {
  const _ParsedShellProgram(this.commands, this.nestedShells);
  final List<_ParsedShellCommand> commands;
  final List<String> nestedShells;

  bool readsSystemCredentialsAt(String? cwd) => commands.any(
    (step) =>
        step.inputPaths.any((path) => isSystemCredentialPath(path, cwd: cwd)) ||
        (step.words.isNotEmpty &&
            readsSystemCredentials(
              _basename(step.words.first).toLowerCase(),
              step.words.sublist(1),
              cwd: cwd,
            )),
  );
}

class _UnwrapResult {
  const _UnwrapResult(
    this.words, {
    this.immediateBlocked,
    this.xargsPlaceholder,
  });
  final List<String> words;
  final CommandRiskAssessment? immediateBlocked;
  final String? xargsPlaceholder;
}

enum _RedirectKind {
  output,
  outputAppend,
  inputFile,
  inputOutput,
  hereString,
  fdDup,
  heredoc,
  heredocStripTabs,
}

_ParsedShellProgram _parseShell(String source) {
  final commands = <_ParsedShellCommand>[];
  final nestedShells = <String>[];

  var words = <String>[];
  var redirects = <_OutputRedirect>[];
  var inputs = <String>[];
  var heredocs = <String>[];
  var hereStrings = <String>[];
  final pendingHeredocs =
      <
        ({String delimiter, bool stripTabs, bool quoted, List<String> target})
      >[];

  // Each entry is `true` while parsing `case` pattern labels up to `)`, and
  // `false` while parsing commands inside the arm up to `;;`/`;&`/`;;&`/`esac`.
  final caseStack = <bool>[];

  _RedirectKind? redirectKind;
  var word = StringBuffer();
  var active = false;
  var unquotedDigitsOnly = false;
  var wordHadQuotesOrEscapes = false;
  String? quote;

  void finishWord() {
    if (!active) return;
    final value = word.toString();
    final wasQuoted = wordHadQuotesOrEscapes;
    final kind = redirectKind;
    redirectKind = null;
    word = StringBuffer();
    active = false;
    unquotedDigitsOnly = false;
    wordHadQuotesOrEscapes = false;

    if (kind == null &&
        !wasQuoted &&
        value == 'esac' &&
        words.isEmpty &&
        caseStack.isNotEmpty) {
      caseStack.removeLast();
      return;
    }

    if (kind == null &&
        !wasQuoted &&
        value == 'in' &&
        words.length == 2 &&
        words.first == 'case') {
      words.add(value);
      commands.add(
        _ParsedShellCommand(
          words: List.unmodifiable(words),
          inputPaths: List.unmodifiable(inputs),
          outputRedirects: List.unmodifiable(redirects),
          heredocs: heredocs,
          hereStrings: List.unmodifiable(hereStrings),
          pipedToNext: false,
        ),
      );
      words = <String>[];
      redirects = <_OutputRedirect>[];
      inputs = <String>[];
      heredocs = <String>[];
      hereStrings = <String>[];
      caseStack.add(true);
      return;
    }

    switch (kind) {
      case null:
        words.add(value);
      case _RedirectKind.output:
        if (!_ignoredRedirectDevices.contains(value)) {
          redirects.add(_OutputRedirect(value, append: false));
        }
      case _RedirectKind.outputAppend:
        if (!_ignoredRedirectDevices.contains(value)) {
          redirects.add(_OutputRedirect(value, append: true));
        }
      case _RedirectKind.hereString:
        hereStrings.add(value);
      case _RedirectKind.heredoc:
        pendingHeredocs.add((
          delimiter: value,
          stripTabs: false,
          quoted: wasQuoted,
          target: heredocs,
        ));
      case _RedirectKind.heredocStripTabs:
        pendingHeredocs.add((
          delimiter: value,
          stripTabs: true,
          quoted: wasQuoted,
          target: heredocs,
        ));
      case _RedirectKind.inputFile:
        inputs.add(value);
      case _RedirectKind.inputOutput:
        inputs.add(value);
        redirects.add(_OutputRedirect(value, append: false));
      case _RedirectKind.fdDup:
        break;
    }
  }

  void discardIoNumberOrFinishWord() {
    if (active && unquotedDigitsOnly && redirectKind == null) {
      word = StringBuffer();
      active = false;
      unquotedDigitsOnly = false;
      wordHadQuotesOrEscapes = false;
    } else {
      finishWord();
    }
  }

  void finishCommand({required bool pipedToNext}) {
    finishWord();
    redirectKind = null;
    if (caseStack.isNotEmpty && caseStack.last) {
      // Newlines inside `case ... in\n  pat)` do not emit commands.
      return;
    }
    if (words.isNotEmpty ||
        redirects.isNotEmpty ||
        inputs.isNotEmpty ||
        heredocs.isNotEmpty ||
        hereStrings.isNotEmpty) {
      commands.add(
        _ParsedShellCommand(
          words: List.unmodifiable(words),
          inputPaths: List.unmodifiable(inputs),
          outputRedirects: List.unmodifiable(redirects),
          heredocs: heredocs,
          hereStrings: List.unmodifiable(hereStrings),
          pipedToNext: pipedToNext,
        ),
      );
    }
    words = <String>[];
    redirects = <_OutputRedirect>[];
    inputs = <String>[];
    heredocs = <String>[];
    hereStrings = <String>[];
  }

  var i = 0;
  while (i < source.length) {
    final c = source[i];
    final inCasePattern = caseStack.isNotEmpty && caseStack.last;

    if (quote == "'") {
      if (c == "'") {
        quote = null;
      } else {
        word.write(c);
      }
      i++;
      continue;
    }

    if (c == r'\') {
      wordHadQuotesOrEscapes = true;
      if (i + 1 >= source.length) {
        word.write(c);
        active = true;
        unquotedDigitsOnly = false;
        i++;
        continue;
      }
      final next = source[i + 1];
      if (next == '\n') {
        i += 2;
        continue;
      }
      if (quote == '"' && !const ['"', r'$', r'\', '`'].contains(next)) {
        word.write(r'\');
      }
      word.write(next);
      active = true;
      unquotedDigitsOnly = false;
      i += 2;
      continue;
    }

    if (c == '`') {
      final sub = _extractBackticks(source, i);
      nestedShells.add(sub.content);
      word.write(r'${sub}');
      active = true;
      unquotedDigitsOnly = false;
      i = sub.nextIndex;
      continue;
    }

    if (c == r'$' && i + 1 < source.length && source[i + 1] == '(') {
      if (i + 2 < source.length && source[i + 2] == '(') {
        final sub = _extractArithmeticParens(source, i + 3);
        _extractSubstitutionsFromText(sub.content, nestedShells);
        word.write('0');
        active = true;
        unquotedDigitsOnly = false;
        i = sub.nextIndex;
        continue;
      }
      final sub = _extractBalancedParens(source, i + 2);
      nestedShells.add(sub.content);
      word.write(r'${sub}');
      active = true;
      unquotedDigitsOnly = false;
      i = sub.nextIndex;
      continue;
    }

    if (quote == '"') {
      if (c == '"') {
        quote = null;
      } else {
        word.write(c);
      }
      i++;
      continue;
    }

    if (c == "'" || c == '"') {
      quote = c;
      active = true;
      unquotedDigitsOnly = false;
      wordHadQuotesOrEscapes = true;
      i++;
      continue;
    }

    if (c == '#' && !active) {
      while (i < source.length && source[i] != '\n') {
        i++;
      }
      continue;
    }

    if (c == ' ' || c == '\t' || c == '\r') {
      finishWord();
      i++;
      continue;
    }

    if (c == '\n') {
      finishCommand(pipedToNext: false);
      i++;
      if (pendingHeredocs.isNotEmpty) {
        for (final pending in pendingHeredocs) {
          final body = StringBuffer();
          while (i < source.length) {
            final lineEnd = source.indexOf('\n', i);
            final rawLine = lineEnd == -1
                ? source.substring(i)
                : source.substring(i, lineEnd);
            i = lineEnd == -1 ? source.length : lineEnd + 1;
            final checkLine = rawLine.endsWith('\r')
                ? rawLine.substring(0, rawLine.length - 1)
                : rawLine;
            final normalizedLine = pending.stripTabs
                ? checkLine.replaceFirst(RegExp(r'^\t+'), '')
                : checkLine;
            if (normalizedLine == pending.delimiter) {
              break;
            }
            body.writeln(checkLine);
          }
          final bodyStr = body.toString();
          if (!pending.quoted) {
            _extractSubstitutionsFromText(bodyStr, nestedShells);
          }
          pending.target.add(bodyStr);
        }
        pendingHeredocs.clear();
      }
      continue;
    }

    if (inCasePattern) {
      if (c == '(' && !active && words.isEmpty) {
        i++;
        continue;
      }
      if (c == '|') {
        finishWord();
        i++;
        continue;
      }
      if (c == ')') {
        word = StringBuffer();
        active = false;
        unquotedDigitsOnly = false;
        wordHadQuotesOrEscapes = false;
        words.clear();
        caseStack[caseStack.length - 1] = false;
        i++;
        continue;
      }
    }

    if (c == ';') {
      final isCaseArmTerminator =
          caseStack.isNotEmpty &&
          !caseStack.last &&
          i + 1 < source.length &&
          (source[i + 1] == ';' || source[i + 1] == '&');
      finishCommand(pipedToNext: false);
      if (isCaseArmTerminator) {
        if (source[i + 1] == ';' &&
            i + 2 < source.length &&
            source[i + 2] == '&') {
          i += 3;
        } else {
          i += 2;
        }
        caseStack[caseStack.length - 1] = true;
        continue;
      }
      if (i + 1 < source.length && source[i + 1] == ';') i++;
      i++;
      continue;
    }

    if (c == '|') {
      if (i + 1 < source.length && source[i + 1] == '|') {
        finishCommand(pipedToNext: false);
        i += 2;
        continue;
      }
      finishCommand(pipedToNext: true);
      if (i + 1 < source.length && source[i + 1] == '&') i++;
      i++;
      continue;
    }

    if (c == '&') {
      if (i + 1 < source.length && source[i + 1] == '>') {
        finishWord();
        if (i + 2 < source.length && source[i + 2] == '>') {
          redirectKind = _RedirectKind.outputAppend;
          i += 3;
        } else {
          redirectKind = _RedirectKind.output;
          i += 2;
        }
        continue;
      }
      if (i + 1 < source.length && source[i + 1] == '&') {
        finishCommand(pipedToNext: false);
        i += 2;
        continue;
      }
      finishCommand(pipedToNext: false);
      i++;
      continue;
    }

    if (c == '>') {
      discardIoNumberOrFinishWord();
      if (i + 1 < source.length) {
        final next = source[i + 1];
        if (next == '>') {
          redirectKind = _RedirectKind.outputAppend;
          i += 2;
          continue;
        }
        if (next == '&') {
          redirectKind = _RedirectKind.fdDup;
          i += 2;
          continue;
        }
        if (next == '|') {
          redirectKind = _RedirectKind.output;
          i += 2;
          continue;
        }
        if (next == '(') {
          final sub = _extractBalancedParens(source, i + 2);
          nestedShells.add(sub.content);
          i = sub.nextIndex;
          continue;
        }
      }
      redirectKind = _RedirectKind.output;
      i++;
      continue;
    }

    if (c == '<') {
      discardIoNumberOrFinishWord();
      if (i + 1 < source.length) {
        final next = source[i + 1];
        if (next == '<') {
          if (i + 2 < source.length && source[i + 2] == '<') {
            redirectKind = _RedirectKind.hereString;
            i += 3;
            continue;
          }
          if (i + 2 < source.length && source[i + 2] == '-') {
            redirectKind = _RedirectKind.heredocStripTabs;
            i += 3;
            continue;
          }
          redirectKind = _RedirectKind.heredoc;
          i += 2;
          continue;
        }
        if (next == '&') {
          redirectKind = _RedirectKind.fdDup;
          i += 2;
          continue;
        }
        if (next == '>') {
          redirectKind = _RedirectKind.inputOutput;
          i += 2;
          continue;
        }
        if (next == '(') {
          final sub = _extractBalancedParens(source, i + 2);
          nestedShells.add(sub.content);
          i = sub.nextIndex;
          continue;
        }
      }
      redirectKind = _RedirectKind.inputFile;
      i++;
      continue;
    }

    if (c == '(') {
      // Standalone arithmetic command `(( init == 0 ))`.
      if (!active &&
          words.every(_shellLeadingControlKeywords.contains) &&
          i + 1 < source.length &&
          source[i + 1] == '(') {
        final sub = _extractArithmeticParens(source, i + 2);
        _extractSubstitutionsFromText(sub.content, nestedShells);
        words.add('true');
        i = sub.nextIndex;
        continue;
      }
      finishCommand(pipedToNext: false);
      commands.add(const _ParsedShellCommand.subshellBoundary(enter: true));
      i++;
      continue;
    }

    if (c == ')') {
      finishCommand(pipedToNext: false);
      commands.add(const _ParsedShellCommand.subshellBoundary(enter: false));
      i++;
      continue;
    }

    final isDigit = c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39;
    unquotedDigitsOnly = !active ? isDigit : (unquotedDigitsOnly && isDigit);
    word.write(c);
    active = true;
    i++;
  }

  finishCommand(pipedToNext: false);
  return _ParsedShellProgram(commands, nestedShells);
}

const Set<String> _ignoredRedirectDevices = {
  '/dev/null',
  '/dev/stdout',
  '/dev/stderr',
  '/dev/tty',
};

void _extractSubstitutionsFromText(String text, List<String> nestedShells) {
  var i = 0;
  while (i < text.length) {
    final c = text[i];
    if (c == r'\' && i + 1 < text.length) {
      i += 2;
      continue;
    }
    if (c == '`') {
      final sub = _extractBackticks(text, i);
      nestedShells.add(sub.content);
      i = sub.nextIndex;
      continue;
    }
    if (c == r'$' && i + 1 < text.length && text[i + 1] == '(') {
      if (i + 2 < text.length && text[i + 2] == '(') {
        final sub = _extractArithmeticParens(text, i + 3);
        _extractSubstitutionsFromText(sub.content, nestedShells);
        i = sub.nextIndex;
        continue;
      }
      final sub = _extractBalancedParens(text, i + 2);
      nestedShells.add(sub.content);
      i = sub.nextIndex;
      continue;
    }
    i++;
  }
}

({String content, int nextIndex}) _extractArithmeticParens(
  String source,
  int startAfterDoubleOpen,
) {
  final buf = StringBuffer();
  var depth = 2;
  String? quote;
  var i = startAfterDoubleOpen;
  while (i < source.length && depth > 0) {
    final c = source[i];
    if (quote == "'") {
      if (c == "'") quote = null;
      buf.write(c);
      i++;
      continue;
    }
    if (c == r'\' && i + 1 < source.length) {
      buf.write(c);
      buf.write(source[i + 1]);
      i += 2;
      continue;
    }
    if (quote == '"') {
      if (c == '"') quote = null;
      buf.write(c);
      i++;
      continue;
    }
    if (c == "'" || c == '"') {
      quote = c;
      buf.write(c);
      i++;
      continue;
    }
    if (c == '(') {
      depth++;
      buf.write(c);
      i++;
      continue;
    }
    if (c == ')') {
      depth--;
      if (depth >= 2) {
        buf.write(c);
      }
      i++;
      continue;
    }
    buf.write(c);
    i++;
  }
  return (content: buf.toString(), nextIndex: i);
}

({String content, int nextIndex}) _extractBalancedParens(
  String source,
  int startIndex,
) {
  final buf = StringBuffer();
  var depth = 1;
  String? quote;
  var atWordBoundary = true;
  var i = startIndex;
  while (i < source.length && depth > 0) {
    final c = source[i];
    if (quote == "'") {
      if (c == "'") quote = null;
      buf.write(c);
      i++;
      continue;
    }
    if (c == r'\' && i + 1 < source.length) {
      buf.write(c);
      buf.write(source[i + 1]);
      atWordBoundary = false;
      i += 2;
      continue;
    }
    if (quote == '"') {
      if (c == '"') quote = null;
      buf.write(c);
      i++;
      continue;
    }
    if (c == "'" || c == '"') {
      quote = c;
      buf.write(c);
      atWordBoundary = false;
      i++;
      continue;
    }
    if (c == '#' && atWordBoundary) {
      while (i < source.length && source[i] != '\n') {
        i++;
      }
      continue;
    }
    if (c == '(') {
      depth++;
      buf.write(c);
      atWordBoundary = true;
      i++;
      continue;
    }
    if (c == ')') {
      depth--;
      if (depth > 0) buf.write(c);
      atWordBoundary = true;
      i++;
      continue;
    }
    buf.write(c);
    atWordBoundary = ' \t\r\n;|&'.contains(c);
    i++;
  }
  return (content: buf.toString(), nextIndex: i);
}

({String content, int nextIndex}) _extractBackticks(
  String source,
  int tickIndex,
) {
  final buf = StringBuffer();
  var i = tickIndex + 1;
  while (i < source.length) {
    final c = source[i];
    if (c == r'\' && i + 1 < source.length) {
      final next = source[i + 1];
      if (next == '`' || next == r'$' || next == r'\') {
        buf.write(next);
      } else {
        buf.write(c);
        buf.write(next);
      }
      i += 2;
      continue;
    }
    if (c == '`') {
      i++;
      break;
    }
    buf.write(c);
    i++;
  }
  return (content: buf.toString(), nextIndex: i);
}

// ---------------------------------------------------------------------------
// Inline Script Lexer & Call Inspector (Python / JS / Ruby / Perl)
// ---------------------------------------------------------------------------

enum _ScriptTokenKind { identifier, string, punct, regex }

class _ScriptToken {
  const _ScriptToken(this.kind, this.value);
  final _ScriptTokenKind kind;
  final String value;
}

class _TokenizedScript {
  const _TokenizedScript(this.tokens, this.shellBacktickCommands);
  final List<_ScriptToken> tokens;
  final List<String> shellBacktickCommands;
}

const Set<String> _scriptIterationKeywords = {
  'for',
  'while',
  'map',
  'walk',
  'glob',
  'iglob',
  'rglob',
  'iterdir',
  'listdir',
  'forEach',
};

const Set<String> _jsRegexPredecessorKeywords = {
  'return',
  'throw',
  'case',
  'typeof',
  'void',
  'delete',
  'in',
  'of',
  'await',
  'yield',
  'else',
  'do',
};

const Set<String> _jsRegexPredecessorPunct = {
  '(',
  ',',
  '=',
  ':',
  '[',
  '!',
  '&',
  '|',
  '?',
  '{',
  '}',
  ';',
  '\n',
  '+',
  '-',
  '*',
  '%',
  '~',
  '^',
  '<',
  '>',
};

_TokenizedScript _tokenizeScript(String code, _ScriptLanguage language) {
  final tokens = <_ScriptToken>[];
  final backtickCommands = <String>[];
  _ScriptToken? lastSignificant;
  var i = 0;

  void addToken(_ScriptToken token) {
    tokens.add(token);
    if (token.value != '\n') {
      lastSignificant = token;
    }
  }

  while (i < code.length) {
    final c = code[i];

    if (c == ' ' || c == '\t' || c == '\r') {
      i++;
      continue;
    }
    if (c == '\n') {
      tokens.add(const _ScriptToken(_ScriptTokenKind.punct, '\n'));
      i++;
      continue;
    }

    if ((language == _ScriptLanguage.python ||
            language == _ScriptLanguage.rubyOrPerl) &&
        c == '#') {
      while (i < code.length && code[i] != '\n') {
        i++;
      }
      continue;
    }

    if (language == _ScriptLanguage.javascript && c == '/') {
      if (i + 1 < code.length && code[i + 1] == '/') {
        while (i < code.length && code[i] != '\n') {
          i++;
        }
        continue;
      }
      if (i + 1 < code.length && code[i + 1] == '*') {
        i += 2;
        while (i + 1 < code.length && !(code[i] == '*' && code[i + 1] == '/')) {
          i++;
        }
        i += 2;
        continue;
      }
      // JavaScript RegExp literal (`/pattern/flags`): consume safely so `\/` or
      // quotes inside `/.../g` cannot trigger fake comments or string desync.
      final canStartRegex =
          lastSignificant == null ||
          (lastSignificant!.kind == _ScriptTokenKind.punct &&
              _jsRegexPredecessorPunct.contains(lastSignificant!.value)) ||
          (lastSignificant!.kind == _ScriptTokenKind.identifier &&
              _jsRegexPredecessorKeywords.contains(lastSignificant!.value));
      if (canStartRegex) {
        final start = i;
        i++;
        var inCharClass = false;
        while (i < code.length && code[i] != '\n') {
          final rc = code[i];
          if (rc == r'\' && i + 1 < code.length) {
            i += 2;
            continue;
          }
          if (rc == '[') {
            inCharClass = true;
          } else if (rc == ']' && inCharClass) {
            inCharClass = false;
          } else if (rc == '/' && !inCharClass) {
            i++;
            while (i < code.length && _isIdentPart(code[i])) {
              i++;
            }
            break;
          }
          i++;
        }
        addToken(
          _ScriptToken(_ScriptTokenKind.regex, code.substring(start, i)),
        );
        continue;
      }
    }

    // Ruby / Perl backtick command execution (`` `rm -rf /` ``).
    if (language == _ScriptLanguage.rubyOrPerl && c == '`') {
      i++;
      final buf = StringBuffer();
      while (i < code.length) {
        if (code[i] == r'\' && i + 1 < code.length) {
          buf.write(code[i + 1]);
          i += 2;
          continue;
        }
        if (code[i] == '`') {
          i++;
          break;
        }
        buf.write(code[i]);
        i++;
      }
      backtickCommands.add(buf.toString());
      addToken(_ScriptToken(_ScriptTokenKind.string, buf.toString()));
      continue;
    }

    if (language == _ScriptLanguage.python &&
        _isPythonStringPrefixAt(code, i)) {
      while (i < code.length && code[i] != "'" && code[i] != '"') {
        i++;
      }
      continue;
    }

    if (c == "'" ||
        c == '"' ||
        (language == _ScriptLanguage.javascript && c == '`')) {
      final triple =
          language == _ScriptLanguage.python &&
          i + 2 < code.length &&
          code[i + 1] == c &&
          code[i + 2] == c;
      final delimLength = triple ? 3 : 1;
      i += delimLength;
      final buf = StringBuffer();
      while (i < code.length) {
        if (code[i] == r'\' && i + 1 < code.length) {
          buf.write(code[i + 1]);
          i += 2;
          continue;
        }
        if (triple) {
          if (i + 2 < code.length &&
              code[i] == c &&
              code[i + 1] == c &&
              code[i + 2] == c) {
            i += 3;
            break;
          }
        } else if (code[i] == c) {
          i++;
          break;
        }
        buf.write(code[i]);
        i++;
      }
      addToken(_ScriptToken(_ScriptTokenKind.string, buf.toString()));
      continue;
    }

    if (_isIdentStart(c) ||
        (c.codeUnitAt(0) >= 0x30 && c.codeUnitAt(0) <= 0x39)) {
      final start = i;
      i++;
      while (i < code.length && _isIdentPart(code[i])) {
        i++;
      }
      addToken(
        _ScriptToken(_ScriptTokenKind.identifier, code.substring(start, i)),
      );
      continue;
    }

    addToken(_ScriptToken(_ScriptTokenKind.punct, c));
    i++;
  }
  return _TokenizedScript(tokens, backtickCommands);
}

bool _isPythonStringPrefixAt(String code, int index) {
  var j = index;
  var count = 0;
  while (j < code.length && count < 2 && 'rRbBuUfF'.contains(code[j])) {
    j++;
    count++;
  }
  return count > 0 && j < code.length && (code[j] == "'" || code[j] == '"');
}

bool _isIdentStart(String c) {
  final code = c.codeUnitAt(0);
  return (code >= 0x41 && code <= 0x5A) ||
      (code >= 0x61 && code <= 0x7A) ||
      c == '_' ||
      c == r'$';
}

bool _isIdentPart(String c) {
  final code = c.codeUnitAt(0);
  return _isIdentStart(c) || (code >= 0x30 && code <= 0x39);
}

class _ScriptImports {
  const _ScriptImports({
    required this.hasFromOsImportRemove,
    required this.subprocessModuleAliases,
    required this.importedSubprocessFunctions,
  });

  final bool hasFromOsImportRemove;
  final Set<String> subprocessModuleAliases;
  final Set<String> importedSubprocessFunctions;
}

_ScriptImports _scanScriptImports(List<_ScriptToken> tokens) {
  var hasFromOsImportRemove = false;
  final moduleAliases = <String>{'os', 'subprocess', 'child_process'};
  final importedFuncs = <String>{};

  for (var i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    // Python `import subprocess as sp`
    if (t.kind == _ScriptTokenKind.identifier &&
        t.value == 'import' &&
        i + 3 < tokens.length &&
        (tokens[i + 1].value == 'subprocess' || tokens[i + 1].value == 'os') &&
        tokens[i + 2].value == 'as' &&
        tokens[i + 3].kind == _ScriptTokenKind.identifier) {
      moduleAliases.add(tokens[i + 3].value);
      continue;
    }
    // Python `from os import ...` or `from subprocess import ...`
    if (t.kind == _ScriptTokenKind.identifier &&
        t.value == 'from' &&
        i + 3 < tokens.length &&
        tokens[i + 2].value == 'import') {
      final mod = tokens[i + 1].value;
      if (mod == 'os' || mod == 'subprocess') {
        for (var k = i + 3; k < tokens.length; k++) {
          final item = tokens[k];
          if (item.value == ';' || item.value == '\n') break;
          if (item.kind != _ScriptTokenKind.identifier) continue;
          if (mod == 'os' &&
              (item.value == 'remove' || item.value == 'unlink')) {
            hasFromOsImportRemove = true;
          }
          if ((mod == 'subprocess' || mod == 'os') &&
              const {
                'run',
                'call',
                'check_call',
                'check_output',
                'Popen',
                'system',
                'popen',
                'execv',
                'execve',
                'execvp',
                'execvpe',
                'execl',
                'execlp',
                'posix_spawn',
                'posix_spawnp',
              }.contains(item.value)) {
            if (k + 2 < tokens.length &&
                tokens[k + 1].value == 'as' &&
                tokens[k + 2].kind == _ScriptTokenKind.identifier) {
              importedFuncs.add(tokens[k + 2].value);
            } else {
              importedFuncs.add(item.value);
            }
          }
        }
      }
      continue;
    }
    // JS `const cp = require('child_process')` or `import * as cp from 'node:child_process'`
    if (t.kind == _ScriptTokenKind.string &&
        (t.value == 'child_process' || t.value == 'node:child_process')) {
      for (var back = i - 1; back >= 0 && i - back <= 12; back--) {
        final bt = tokens[back];
        if (bt.value == ';' || bt.value == '\n') break;
        if (bt.value == '=' &&
            back >= 1 &&
            tokens[back - 1].kind == _ScriptTokenKind.identifier) {
          moduleAliases.add(tokens[back - 1].value);
          break;
        }
        if (bt.value == 'from' &&
            back >= 1 &&
            tokens[back - 1].kind == _ScriptTokenKind.identifier) {
          moduleAliases.add(tokens[back - 1].value);
          break;
        }
      }
    }
  }

  return _ScriptImports(
    hasFromOsImportRemove: hasFromOsImportRemove,
    subprocessModuleAliases: moduleAliases,
    importedSubprocessFunctions: importedFuncs,
  );
}

String? _joinPathSegmentsFromTokens(List<_ScriptToken> exprTokens) {
  if (exprTokens.isEmpty) return null;
  // Exclude keyword option tokens after `=`/`:` so only path segments are joined.
  final segments = <String>[];
  for (var i = 0; i < exprTokens.length; i++) {
    final t = exprTokens[i];
    if ((t.value == '=' || t.value == ':') && i >= 1) {
      break;
    }
    if (t.kind == _ScriptTokenKind.string && t.value.isNotEmpty) {
      segments.add(t.value);
    }
  }
  if (segments.isEmpty) return null;
  return segments.length == 1 ? segments.single : p.posix.joinAll(segments);
}

class _ScriptCall {
  const _ScriptCall({
    required this.qualifiedName,
    required this.leafName,
    required this.argTokens,
    required this.receiverPathLiteral,
  });

  final String qualifiedName;
  final String leafName;
  final List<List<_ScriptToken>> argTokens;
  final String? receiverPathLiteral;

  String? get targetPathLiteral => _pathAtArg(0);

  String? _pathAtArg(int index) {
    if (index >= argTokens.length) return null;
    final arg = argTokens[index];
    if (arg.length == 1 && arg.single.kind == _ScriptTokenKind.string) {
      return arg.single.value;
    }
    return _joinPathSegmentsFromTokens(arg);
  }

  bool get firstArgDisplaysNegativeOneOrInit {
    if (argTokens.isEmpty) return false;
    final first = argTokens.first.where((t) => t.value != '\n').toList();
    if (first.length == 2 && first[0].value == '-' && first[1].value == '1') {
      return true;
    }
    return first.length == 1 && first[0].value == '1';
  }

  bool get hasRecursiveTrueOption {
    for (final arg in argTokens.skip(1)) {
      for (var i = 0; i < arg.length - 2; i++) {
        if (arg[i].value == 'recursive' &&
            (arg[i + 1].value == ':' || arg[i + 1].value == '=') &&
            (arg[i + 2].value == 'true' || arg[i + 2].value == 'True')) {
          return true;
        }
      }
    }
    return false;
  }
}

_ScriptCall? _readScriptCallAt(List<_ScriptToken> tokens, int index) {
  if (tokens[index].kind != _ScriptTokenKind.identifier) return null;
  if (index > 0 && tokens[index - 1].value == '.') {
    if (index >= 2 && tokens[index - 2].value == ')') {
      final receiver = _extractReceiverPathBeforeParen(tokens, index - 2);
      final chain = _collectDottedChain(tokens, index);
      if (chain.nextIndex >= tokens.length ||
          tokens[chain.nextIndex].value != '(') {
        return null;
      }
      final parsedArgs = _collectCallArguments(tokens, chain.nextIndex + 1);
      return _ScriptCall(
        qualifiedName: chain.parts.join('.'),
        leafName: chain.parts.last,
        argTokens: parsedArgs,
        receiverPathLiteral: receiver,
      );
    }
    return null;
  }

  final chain = _collectDottedChain(tokens, index);
  if (chain.nextIndex >= tokens.length ||
      tokens[chain.nextIndex].value != '(') {
    return null;
  }
  final parsedArgs = _collectCallArguments(tokens, chain.nextIndex + 1);
  return _ScriptCall(
    qualifiedName: chain.parts.join('.'),
    leafName: chain.parts.last,
    argTokens: parsedArgs,
    receiverPathLiteral: null,
  );
}

({List<String> parts, int nextIndex}) _collectDottedChain(
  List<_ScriptToken> tokens,
  int start,
) {
  final parts = <String>[tokens[start].value];
  var i = start + 1;
  while (i + 1 < tokens.length &&
      tokens[i].value == '.' &&
      tokens[i + 1].kind == _ScriptTokenKind.identifier) {
    parts.add(tokens[i + 1].value);
    i += 2;
  }
  return (parts: parts, nextIndex: i);
}

List<List<_ScriptToken>> _collectCallArguments(
  List<_ScriptToken> tokens,
  int startAfterOpenParen,
) {
  final args = <List<_ScriptToken>>[];
  var current = <_ScriptToken>[];
  var parenDepth = 1;
  var bracketDepth = 0;
  var braceDepth = 0;

  for (var i = startAfterOpenParen; i < tokens.length; i++) {
    final t = tokens[i];
    if (t.kind == _ScriptTokenKind.punct) {
      if (t.value == '(') {
        parenDepth++;
      } else if (t.value == ')') {
        parenDepth--;
        if (parenDepth == 0) {
          if (current.isNotEmpty) args.add(current);
          break;
        }
      } else if (t.value == '[') {
        bracketDepth++;
      } else if (t.value == ']' && bracketDepth > 0) {
        bracketDepth--;
      } else if (t.value == '{') {
        braceDepth++;
      } else if (t.value == '}' && braceDepth > 0) {
        braceDepth--;
      } else if (t.value == ',' &&
          parenDepth == 1 &&
          bracketDepth == 0 &&
          braceDepth == 0) {
        args.add(current);
        current = <_ScriptToken>[];
        continue;
      }
    }
    if (t.value != '\n') {
      current.add(t);
    }
  }
  return args;
}

/// Extracts and joins all string literal segments across a chained constructor
/// or path expression such as `Path('/home/u').joinpath('.ssh', 'authorized_keys')`
/// or `(Path('/root/.ssh/authorized_keys'))`.
String? _extractReceiverPathBeforeParen(
  List<_ScriptToken> tokens,
  int closeParenIndex,
) {
  final groups = <List<String>>[];
  var currentClose = closeParenIndex;

  while (currentClose >= 0) {
    var depth = 1;
    var openIndex = currentClose - 1;
    while (openIndex >= 0 && depth > 0) {
      if (tokens[openIndex].value == ')') {
        depth++;
      } else if (tokens[openIndex].value == '(') {
        depth--;
        if (depth == 0) break;
      }
      openIndex--;
    }
    if (openIndex < 0) break;

    // Collect string literals inside `( ... )` at top level or simple constructor.
    final literals = <String>[];
    for (var k = openIndex + 1; k < currentClose; k++) {
      if (tokens[k].kind == _ScriptTokenKind.string &&
          tokens[k].value.isNotEmpty) {
        literals.add(tokens[k].value);
      }
    }
    if (literals.isNotEmpty) {
      groups.add(literals);
    }

    // Walk back across `.method(...)` chaining: `Path('/a').joinpath('b')`.
    if (openIndex >= 3 &&
        tokens[openIndex - 1].kind == _ScriptTokenKind.identifier &&
        tokens[openIndex - 2].value == '.' &&
        tokens[openIndex - 3].value == ')') {
      currentClose = openIndex - 3;
      continue;
    }
    break;
  }

  if (groups.isEmpty) return null;
  final ordered = <String>[for (final group in groups.reversed) ...group];
  return ordered.length == 1 ? ordered.single : p.posix.joinAll(ordered);
}

bool _scriptReadsCredentials(_ScriptCall call, String? cwd) {
  final leaf = call.leafName;
  final isOpen = leaf == 'open' || leaf == 'openSync' || leaf == 'fopen';
  if (!isOpen &&
      !const {
        'read_text',
        'read_bytes',
        'read',
        'readlines',
        'readFile',
        'readFileSync',
        'readTextFile',
        'readTextFileSync',
        'createReadStream',
        'file_get_contents',
        'copy',
        'copy2',
        'copyfile',
        'copyFile',
        'copyFileSync',
      }.contains(leaf)) {
    return false;
  }
  // Path('…').read_bytes() uses the receiver, whereas
  // require('fs').readFileSync('…') uses the first argument.
  final receiver = call.receiverPathLiteral;
  final receiverIsStore =
      receiver != null && isSystemCredentialPath(receiver, cwd: cwd);
  final argument = call.targetPathLiteral;
  if (!receiverIsStore &&
      (argument == null || !isSystemCredentialPath(argument, cwd: cwd))) {
    return false;
  }
  if (isOpen) {
    final index = receiverIsStore ? 0 : 1;
    if (index < call.argTokens.length) {
      final mode = call.argTokens[index];
      if (mode.any(
        (t) =>
            t.value == 'O_WRONLY' ||
            (t.kind == _ScriptTokenKind.string &&
                RegExp(r'^[wax][bt]?$').hasMatch(t.value)),
      )) {
        return false;
      }
    }
  }
  return true;
}

CommandRiskAssessment? _assessScriptWriteOrMove(
  _ScriptCall call, {
  required String originalCommand,
  required String? cwd,
}) {
  final leaf = call.leafName;
  final name = call.qualifiedName;

  CommandRiskAssessment? classifyWriteDestination(String rawPath) {
    final resolved = _resolvePath(rawPath, cwd);
    if (isRawDiskDevicePath(resolved)) {
      return CommandRiskAssessment(
        level: CommandRiskLevel.blocked,
        matchedRule: 'redirect_to_disk_device',
        command: originalCommand,
      );
    }
    if (_isSysrqTriggerPath(resolved)) {
      return _confirm('system_power', originalCommand);
    }
    if (_isLockoutConfigOverwriteTarget(resolved) ||
        _isLockoutConfigOverwriteTarget(rawPath)) {
      return _confirm('remote_access_lockout', originalCommand);
    }
    if (_isImmutableOsBinaryOrBootFile(resolved)) {
      return _confirm(
        'destructive_file_operation',
        originalCommand,
        disconnectRisk: _isRemoteAccessLockoutPath(rawPath, cwd: cwd),
      );
    }
    return null;
  }

  // Move / rename (`os.rename`, `os.replace`, `shutil.move`, `fs.renameSync`, `FileUtils.mv`).
  if (const {
        'os.rename',
        'os.replace',
        'shutil.move',
        'fs.rename',
        'fs.renameSync',
        'fsp.rename',
        'fsPromises.rename',
        'FileUtils.mv',
        'FileUtils.move',
        'Deno.rename',
        'Deno.renameSync',
      }.contains(name) ||
      leaf == 'renameSync') {
    final src = call._pathAtArg(0);
    final dst = call._pathAtArg(1);
    if (dst != null) {
      final dstHit = classifyWriteDestination(dst);
      if (dstHit != null) return dstHit;
    }
    if (src != null &&
        _isCriticalSystemOrLockoutDeleteTarget(
          src,
          recursive: true,
          cwd: cwd,
        )) {
      return _confirm(
        'system_root_delete',
        originalCommand,
        disconnectRisk: _isRemoteAccessLockoutPath(src, cwd: cwd),
      );
    }
    return null;
  }

  if (leaf == 'write_bytes' || leaf == 'write_text') {
    final target = call.receiverPathLiteral;
    return target == null ? null : classifyWriteDestination(target);
  }

  final firstPath = call.targetPathLiteral;
  if (firstPath == null) return null;

  if (const {
    'writeFile',
    'writeFileSync',
    'appendFile',
    'appendFileSync',
    'createWriteStream',
    'truncate',
    'truncateSync',
    'writeTextFile',
    'writeTextFileSync',
  }.contains(leaf)) {
    return classifyWriteDestination(firstPath);
  }

  if (name == 'open' || name == 'io.open' || name == 'File.open') {
    if (call.argTokens.length < 2) return null;
    final writes = call.argTokens
        .skip(1)
        .any(
          (arg) => arg.any(
            (t) =>
                t.kind == _ScriptTokenKind.string &&
                (t.value.contains('w') ||
                    t.value.contains('a') ||
                    t.value.contains('+')),
          ),
        );
    return writes ? classifyWriteDestination(firstPath) : null;
  }

  if (name == 'os.open' || leaf == 'openSync') {
    final writes = call.argTokens
        .skip(1)
        .any(
          (arg) => arg.any(
            (t) =>
                t.value == 'O_WRONLY' ||
                t.value == 'O_RDWR' ||
                t.value == 'O_TRUNC' ||
                (t.kind == _ScriptTokenKind.string &&
                    (t.value.contains('w') || t.value.contains('+'))),
          ),
        );
    return writes ? classifyWriteDestination(firstPath) : null;
  }

  return null;
}

bool _isSubprocessCall(
  String qualifiedName,
  String leafName,
  _ScriptImports imports,
) {
  if (const {
    'exec',
    'spawn',
    'execFile',
    'popen',
    'system',
  }.contains(qualifiedName)) {
    return true;
  }
  if (imports.importedSubprocessFunctions.contains(qualifiedName)) {
    return true;
  }
  final dot = qualifiedName.indexOf('.');
  if (dot != -1) {
    final prefix = qualifiedName.substring(0, dot);
    if (imports.subprocessModuleAliases.contains(prefix) &&
        const {
          'system',
          'popen',
          'run',
          'call',
          'check_call',
          'check_output',
          'Popen',
          'exec',
          'execSync',
          'spawn',
          'spawnSync',
          'execFile',
          'execFileSync',
          'execv',
          'execve',
          'execvp',
          'execvpe',
          'execl',
          'execlp',
          'posix_spawn',
          'posix_spawnp',
        }.contains(leafName)) {
      return true;
    }
  }
  return const {
    'execSync',
    'spawnSync',
    'execFileSync',
    'spawn',
    'execFile',
    'check_call',
    'check_output',
    'Popen',
    'system',
    'execv',
    'execve',
    'execvp',
    'execvpe',
    'execl',
    'execlp',
    'posix_spawn',
    'posix_spawnp',
  }.contains(leafName);
}

List<_ScriptToken> _stripKeywordPrefix(List<_ScriptToken> arg) {
  if (arg.length >= 3 &&
      arg[0].kind == _ScriptTokenKind.identifier &&
      arg[1].value == '=') {
    return arg.sublist(2);
  }
  return arg;
}

String? _extractSubprocessCommand(_ScriptCall call) {
  if (call.argTokens.isEmpty) return null;
  var first = _stripKeywordPrefix(call.argTokens.first);
  for (final rawArg in call.argTokens) {
    if (rawArg.length >= 3 &&
        (rawArg[0].value == 'args' || rawArg[0].value == 'cmd') &&
        rawArg[1].value == '=') {
      first = rawArg.sublist(2);
      break;
    }
  }
  if (first.isEmpty) return null;

  // `spawn('systemctl', ['stop', 'sshd'])` / `os.execvp('rm', ['rm', '-rf', '/'])`.
  if (first.first.kind == _ScriptTokenKind.string &&
      call.argTokens.length >= 2) {
    final second = _stripKeywordPrefix(call.argTokens[1]);
    if (second.isNotEmpty && second.first.value == '[') {
      final seq = <String>[
        for (final t in second)
          if (t.kind == _ScriptTokenKind.string) t.value,
      ];
      final head = first.first.value;
      final skipDuplicateArgv0 =
          (call.leafName.startsWith('execv') ||
              call.leafName.startsWith('posix_spawn')) &&
          seq.isNotEmpty &&
          _basename(seq.first) == _basename(head);
      final words = <String>[
        _shellQuoteWord(head),
        for (final s in skipDuplicateArgv0 ? seq.skip(1) : seq)
          _shellQuoteWord(s),
      ];
      return words.join(' ');
    }
  }

  if (first.length == 1 && first.single.kind == _ScriptTokenKind.string) {
    return first.single.value;
  }

  if (first.first.value == '[' || first.first.value == '(') {
    final words = <String>[
      for (final t in first)
        if (t.kind == _ScriptTokenKind.string) _shellQuoteWord(t.value),
    ];
    if (words.isNotEmpty) {
      return words.join(' ');
    }
  }
  return null;
}

String _shellQuoteWord(String word) =>
    RegExp(r'^[a-zA-Z0-9_./:@%+=,-]+$').hasMatch(word)
    ? word
    : "'${word.replaceAll("'", r"'\''")}'";

bool _isScriptRecursiveDeleteCall(_ScriptCall call) {
  final leaf = call.leafName;
  final name = call.qualifiedName;
  if (const {
    'rmtree',
    'removedirs',
    'remove_all',
    'rmdirSync',
    'rm_rf',
    'rm_r',
    'remove_entry_secure',
    'remove_tree',
  }.contains(leaf)) {
    return true;
  }
  if ((leaf == 'rmSync' ||
          leaf == 'rm' ||
          leaf == 'rmdir' ||
          name == 'Deno.remove' ||
          name == 'Deno.removeSync') &&
      call.hasRecursiveTrueOption) {
    return true;
  }
  return false;
}

bool _isScriptSingleDeleteCall(
  _ScriptCall call, {
  required bool hasFromOsImportRemove,
}) {
  final name = call.qualifiedName;
  final leaf = call.leafName;
  if (const {
    'os.remove',
    'os.unlink',
    'os.rmdir',
    'File.delete',
    'File.unlink',
    'FileUtils.rm',
    'FileUtils.rm_f',
    'Deno.remove',
    'Deno.removeSync',
  }.contains(name)) {
    return true;
  }
  if (const {
    'unlink',
    'unlinkSync',
    'rmSync',
    'rmdir',
    'rmdirSync',
  }.contains(leaf)) {
    return !call.hasRecursiveTrueOption;
  }
  if ((name == 'fs.rm' ||
          name == 'fsp.rm' ||
          name == 'fsPromises.rm' ||
          name == 'fs.promises.rm') &&
      !call.hasRecursiveTrueOption) {
    return true;
  }
  if (hasFromOsImportRemove && name == 'remove') return true;
  return false;
}
