#!/usr/bin/env python3
"""One shard of the nightly UI run: its part of the test classes, the failed tests once more, and a summary.

usage: nightly_ui.py SHARD SHARDS SIMULATOR_ID OUT_DIR   (after xcodebuild build-for-testing into build/DerivedData)

The summary says how many tests the whole target holds and how many of this shard ran, so that a run that found or
ran too few tests is seen. It is written for a broken run too, with what broke.
"""
import json
import pathlib
import subprocess
import sys

TARGET = 'BlocwerkCompanionUITests'


def xcodebuild(device, *more):
    command = ['xcodebuild', 'test-without-building', '-quiet', '-project', 'BlocwerkCompanion.xcodeproj',
               '-scheme', TARGET, '-destination', f'platform=iOS Simulator,id={device}',
               '-derivedDataPath', 'build/DerivedData', '-parallel-testing-enabled', 'NO',
               'CODE_SIGNING_ALLOWED=NO', *more]
    return subprocess.call(command)


def enumerate_tests(device, out):
    """Every test of the target, as 'Class/method'."""
    path = out / 'tests.json'
    path.unlink(missing_ok=True)
    xcodebuild(device, '-enumerate-tests', '-test-enumeration-style', 'flat', '-test-enumeration-format', 'json',
               '-test-enumeration-output-path', str(path))
    return parse_enumeration(json.loads(path.read_text()))


def parse_enumeration(data):
    names = [test['identifier'] for value in data.get('values', []) for test in value.get('enabledTests', [])]
    return sorted(name.split('/', 1)[1] for name in names if name.startswith(TARGET + '/') and name.count('/') == 2)


def shard_classes(tests, shard, shards):
    """The classes of one shard (1-based): the largest first, each to the shard with the fewest tests."""
    sizes = {}
    for test in tests:
        name = test.split('/')[0]
        sizes[name] = sizes.get(name, 0) + 1
    loads = [0] * shards
    picked = [[] for _ in range(shards)]
    for name in sorted(sizes, key=lambda n: (-sizes[n], n)):
        lightest = loads.index(min(loads))
        loads[lightest] += sizes[name]
        picked[lightest].append(name)
    return picked[shard - 1]


def run(device, out, label, only):
    """Runs the named classes or tests; the result bundle's summary, empty when there is none."""
    bundle = out / f'{label}.xcresult'
    xcodebuild(device, '-resultBundlePath', str(bundle),
               '-test-timeouts-enabled', 'YES', '-default-test-execution-time-allowance', '300',
               *[f'-only-testing:{TARGET}/{name}' for name in only])
    done = subprocess.run(['xcrun', 'xcresulttool', 'get', 'test-results', 'summary', '--path', str(bundle)],
                          capture_output=True, text=True)
    return json.loads(done.stdout) if done.stdout.strip() else {}


def count(summary):
    return sum(summary.get(key, 0) for key in ('passedTests', 'failedTests', 'skippedTests', 'expectedFailures'))


def failed_names(summary):
    names = [failure.get('testIdentifierString', '') for failure in summary.get('testFailures', [])]
    return sorted({name[:-2] if name.endswith('()') else name for name in names})


def judge(expected, first, again):
    """What a shard's two runs say. `again` is the retry's summary, or None when nothing failed."""
    result = {'expected': expected, 'ran': count(first), 'skipped': first.get('skippedTests', 0),
              'failed': [], 'flaky': [], 'error': None}
    failed = failed_names(first)
    if not first:
        result['error'] = 'the run left no result'
    elif first.get('result') != 'Passed' and not failed:
        result['error'] = 'the run did not pass and names no failed test'
    if again is not None:
        # Only a retry that ran every failed test can clear one.
        whole = count(again) == len(failed) and again.get('skippedTests', 0) == 0
        still = failed_names(again) if whole else failed
        result['failed'] = [name for name in failed if name in still]
        result['flaky'] = [name for name in failed if name not in still]
        if whole and again.get('result') != 'Passed' and not result['failed']:
            result['error'] = 'the retry did not pass and names no failed test'
    return result


def shard_run(shard, shards, device, out, save):
    tests = enumerate_tests(device, out)
    classes = shard_classes(tests, shard, shards)
    expected = sum(1 for test in tests if test.split('/')[0] in classes)
    if not expected:
        return {'total': len(tests), 'error': 'no tests for this shard'}
    first = run(device, out, 'first', classes)
    failed = failed_names(first)
    if failed:
        # The time limit may cut the retry: the first run's failures must not go with it.
        save({'total': len(tests), **judge(expected, first, None), 'failed': failed, 'error': 'the retry did not finish'})
    again = run(device, out, 'retry', failed) if failed and all('/' in name for name in failed) else None
    result = judge(expected, first, again)
    if failed and again is None:
        result['failed'] = failed
    return {'total': len(tests), **result}


def main(shard, shards, device, out):
    out = pathlib.Path(out)
    out.mkdir(parents=True, exist_ok=True)
    summary = {'shard': shard, 'shards': shards, 'error': 'the shard did not finish'}

    def save(part):
        summary.update(part)
        (out / f'shard-{shard}.json').write_text(json.dumps(summary, indent=1))

    try:
        done = shard_run(shard, shards, device, out, save)
        summary = {'shard': shard, 'shards': shards, **done}
    finally:
        save({})
        print(json.dumps(summary, indent=1))
    return 0 if not summary.get('error') and not summary.get('failed') else 1


if __name__ == '__main__':
    sys.exit(main(int(sys.argv[1]), int(sys.argv[2]), sys.argv[3], sys.argv[4]))
