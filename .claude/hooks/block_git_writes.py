#!/usr/bin/env python3
"""PreToolUse hook: the maintainer makes every commit, push, and history change.

Blocks git and gh commands that stage, commit, push, or rewrite repository state. Read-only git
(status, diff, log, show, blame, branch listing) is allowed. Exit code 2 blocks the call and shows
the message to Claude Code.
"""
import json
import shlex
import sys

GIT_WRITE = {
    'add', 'am', 'apply', 'checkout', 'cherry-pick', 'clean', 'commit', 'merge', 'mv', 'pull',
    'push', 'rebase', 'reset', 'restore', 'revert', 'rm', 'stash', 'switch', 'tag', 'update-ref',
    'update-index', 'worktree', 'filter-branch', 'replace', 'notes', 'gc', 'prune',
}
GIT_BRANCH_WRITE = {'-d', '-D', '--delete', '-m', '-M', '--move', '-c', '-C', '--copy', '-f', '--force'}
GH_WRITE = {
    ('pr', 'create'), ('pr', 'merge'), ('pr', 'close'), ('pr', 'edit'), ('pr', 'review'),
    ('repo', 'create'), ('repo', 'delete'), ('repo', 'edit'), ('repo', 'rename'), ('repo', 'sync'),
    ('release', 'create'), ('release', 'delete'), ('release', 'edit'),
}
# Options that take a separate value before the git subcommand
GIT_OPTS_WITH_VALUE = {'-C', '-c', '--git-dir', '--work-tree', '--namespace', '--exec-path'}
SHELLS = {'bash', 'sh', 'zsh', 'dash', 'ksh'}
CONFIG_WRITE_FLAGS = {'--unset', '--unset-all', '--add', '--replace-all', '--rename-section',
                      '--remove-section', '--edit', '-e'}

MESSAGE = ('Blocked: the maintainer makes all commits, pushes, and history changes. '
           'Propose the commands instead (run /commit-plan).')


def segment_is_write(segment: str) -> bool:
    try:
        tokens = shlex.split(segment, posix=True)
    except ValueError:
        tokens = segment.split()
    for i, tok in enumerate(tokens):
        name = tok.rsplit('/', 1)[-1]
        if name == 'git':
            j = i + 1
            while j < len(tokens) and tokens[j].startswith('-'):
                j += 2 if tokens[j] in GIT_OPTS_WITH_VALUE else 1
            if j >= len(tokens):
                return False
            sub = tokens[j]
            if sub in GIT_WRITE:
                return True
            if sub == 'branch' and any(t in GIT_BRANCH_WRITE for t in tokens[j + 1:]):
                return True
            if sub == 'config':
                rest = tokens[j + 1:]
                if any(t in CONFIG_WRITE_FLAGS for t in rest):
                    return True
                positional = [t for t in rest if not t.startswith('-')]
                return len(positional) >= 2          # `git config key value` writes; `git config key` reads
            return False
        if name in SHELLS and '-c' in tokens[i + 1:]:
            k = tokens.index('-c', i + 1)
            if k + 1 < len(tokens) and is_write(tokens[k + 1]):   # bash -c "git commit ..."
                return True
        if name == 'eval' and i + 1 < len(tokens) and is_write(' '.join(tokens[i + 1:])):
            return True
        if name == 'gh' and i + 2 < len(tokens):
            if (tokens[i + 1], tokens[i + 2]) in GH_WRITE:
                return True
    return False


def split_segments(command: str) -> list[str]:
    """Split on shell separators outside quotes."""
    segments, buf, quote, i = [], [], None, 0
    while i < len(command):
        c = command[i]
        if quote:
            buf.append(c)
            if c == quote:
                quote = None
        elif c in ('"', "'"):
            quote = c; buf.append(c)
        elif command.startswith(('&&', '||'), i):
            segments.append(''.join(buf)); buf = []; i += 1
        elif c in ';|&\n()':
            segments.append(''.join(buf)); buf = []
        else:
            buf.append(c)
        i += 1
    segments.append(''.join(buf))
    return [seg for seg in segments if seg.strip()]


def is_write(command: str) -> bool:
    return any(segment_is_write(seg) for seg in split_segments(command))


def main() -> int:
    event = json.load(sys.stdin)
    if event.get('tool_name') != 'Bash':
        return 0
    command = (event.get('tool_input') or {}).get('command', '')
    if is_write(command):
        print(MESSAGE, file=sys.stderr)
        return 2
    return 0


if __name__ == '__main__':
    sys.exit(main())
