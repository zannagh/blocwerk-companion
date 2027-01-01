#!/usr/bin/env python3
"""The nightly run's issue, and what a cut retry leaves. Run: python3 scripts/test_nightly_issue.py"""
import json
import pathlib
import sys
import tempfile
import unittest
from unittest import mock

sys.dont_write_bytecode = True

import nightly_report  # noqa: E402
import nightly_ui  # noqa: E402


class FakeGh:
    """The open issues; lists them only for the author `gh` really matches."""

    def __init__(self, *numbers):
        self.issues = [{'number': n, 'title': nightly_report.TITLE} for n in numbers]
        self.calls = []

    def __call__(self, *args, text=None):
        if args[:2] == ('issue', 'list'):
            author = args[args.index('--author') + 1]
            return json.dumps(self.issues if author == 'github-actions[bot]' else [])
        self.calls.append(' '.join(args[1:3]))
        return ''


def told(fake, red):
    with mock.patch.object(nightly_report, 'gh', fake):
        nightly_report.tell(red, 'text', [], 'url')
    return fake.calls


class Issue(unittest.TestCase):
    def test_red_with_none_there_opens_one(self):
        self.assertEqual(told(FakeGh(), True), ['create --title'])

    def test_red_with_one_there_writes_into_it(self):
        self.assertEqual(told(FakeGh(7), True), ['edit 7', 'comment 7'])

    def test_red_with_two_there_writes_into_the_newest_only(self):
        self.assertEqual(told(FakeGh(9, 7), True), ['edit 9', 'comment 9'])

    def test_green_closes_every_one(self):
        self.assertEqual(told(FakeGh(9, 7), False), ['comment 9', 'close 9', 'comment 7', 'close 7'])

    def test_green_with_none_there_does_nothing(self):
        self.assertEqual(told(FakeGh(), False), [])

    def test_another_title_is_left_alone(self):
        fake = FakeGh(7)
        fake.issues[0]['title'] = 'Something else'
        self.assertEqual(told(fake, False), [])


class CutRetry(unittest.TestCase):
    def test_the_first_run_s_failures_are_kept(self):
        first = {'passedTests': 1, 'failedTests': 1, 'result': 'Failed',
                 'testFailures': [{'testIdentifierString': 'A/testOne()'}]}
        with tempfile.TemporaryDirectory() as folder, \
                mock.patch.object(nightly_ui, 'enumerate_tests', return_value=['A/testOne', 'A/testTwo']), \
                mock.patch.object(nightly_ui, 'run', side_effect=[first, KeyboardInterrupt]), \
                mock.patch('builtins.print'):
            with self.assertRaises(KeyboardInterrupt):
                nightly_ui.main(1, 1, 'device', folder)
            kept = json.loads((pathlib.Path(folder) / 'shard-1.json').read_text())
        self.assertEqual((kept['failed'], kept['error']), (['A/testOne'], 'the retry did not finish'))


if __name__ == '__main__':
    unittest.main()
