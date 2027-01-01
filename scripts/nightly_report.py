#!/usr/bin/env python3
"""The nightly UI run's verdict over all shards, and the one issue that says when it is red.

usage: nightly_report.py SUMMARY_DIR SHARDS

Reads GH_TOKEN (through `gh`), SHA, SINCE (the last green night's commit, may be empty), RUN_URL and WRITE_ISSUE
("true" only on main). Exit 0 when the night is green, 1 when it is red.
"""
import json
import os
import pathlib
import re
import subprocess
import sys

TITLE = 'Nightly UI tests are red'


def read_summaries(folder):
    return [json.loads(path.read_text()) for path in sorted(pathlib.Path(folder).rglob('shard-*.json'))]


def verdict(summaries, shards):
    """(problems, failed, flaky). Green only with no problem and no failed test."""
    problems = []
    missing = sorted(set(range(1, shards + 1)) - {s.get('shard') for s in summaries})
    if missing:
        problems.append('no result from shard ' + ', '.join(map(str, missing)))
    for s in summaries:
        if s.get('error'):
            problems.append(f"shard {s.get('shard')}: {s['error']}")
        elif s.get('ran') != s.get('expected'):
            problems.append(f"shard {s.get('shard')}: {s.get('ran')} of {s.get('expected')} tests ran")
    totals = {s.get('total') for s in summaries}
    if len(totals) != 1 or not all(totals):
        problems.append('the shards do not agree on a number of tests in the target, or it is 0')
    elif not missing:
        ran, total = sum(s.get('ran', 0) for s in summaries), totals.pop()
        if ran != total:
            problems.append(f'{ran} tests ran, the target holds {total}')
    failed = sorted(name for s in summaries for name in s.get('failed', []))
    flaky = sorted(name for s in summaries for name in s.get('flaky', []))
    return problems, failed, flaky


def plain(name):
    """A test name as text that no markdown reads: anything unusual becomes "?"."""
    return re.sub(r'[^A-Za-z0-9_/().: ,-]', '?', name)[:200]


def block(title, lines):
    if not lines:
        return ''
    return f'\n**{title}**\n\n```text\n' + '\n'.join(plain(line) for line in lines) + '\n```\n'


def body(problems, failed, flaky, sha, since, run_url):
    span = f'{since}...{sha}' if since else sha
    return (f'The nightly UI run is red.\n\nCommits since the last green night: {span}\nRun: {run_url}\n'
            + block('What broke', problems) + block('Failed twice', failed)
            + block('Flaky (passed on the second try)', flaky))


def gh(*args, text=None):
    done = subprocess.run(['gh', *args], input=text, capture_output=True, text=True, check=True)
    return done.stdout


def open_issues():
    """The numbers of the open issues this workflow made, the newest first."""
    # "github-actions[bot]": `app/github-actions` matches nothing here.
    listed = json.loads(gh('issue', 'list', '--state', 'open', '--author', 'github-actions[bot]', '--limit', '100',
                           '--json', 'number,title'))
    return [str(issue['number']) for issue in listed if issue['title'] == TITLE]


def tell(red, text, flaky, run_url):
    numbers = open_issues()
    if red and not numbers:
        gh('issue', 'create', '--title', TITLE, '--body-file', '-', text=text)
    elif red:
        gh('issue', 'edit', numbers[0], '--body-file', '-', text=text)
        gh('issue', 'comment', numbers[0], '--body', f'Red again: {run_url}')
    else:
        note = f'Green again: {run_url}\n' + block('Flaky (passed on the second try)', flaky)
        for number in numbers:
            gh('issue', 'comment', number, '--body-file', '-', text=note)
            gh('issue', 'close', number)


def main(folder, shards):
    problems, failed, flaky = verdict(read_summaries(folder), shards)
    red = bool(problems or failed)
    sha, since, run_url = (os.environ.get(key, '') for key in ('SHA', 'SINCE', 'RUN_URL'))
    said = (body(problems, failed, flaky, sha, since, run_url) if red
            else 'The nightly UI run is green.\n' + block('Flaky (passed on the second try)', flaky))
    print(said)
    if os.environ.get('GITHUB_STEP_SUMMARY'):
        with open(os.environ['GITHUB_STEP_SUMMARY'], 'a') as out:
            out.write(said)
    if os.environ.get('WRITE_ISSUE') == 'true':
        tell(red, said, flaky, run_url)
    return 1 if red else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1], int(sys.argv[2])))
