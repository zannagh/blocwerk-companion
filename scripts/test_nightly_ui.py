#!/usr/bin/env python3
"""The nightly run's sharding and verdict. Run: python3 scripts/test_nightly_ui.py"""
import sys
import unittest

sys.dont_write_bytecode = True

import nightly_report  # noqa: E402
import nightly_ui  # noqa: E402


def summary(passed, failed=(), skipped=0, result=None):
    return {'passedTests': passed, 'failedTests': len(failed), 'skippedTests': skipped,
            'result': result or ('Failed' if failed else 'Passed'),
            'testFailures': [{'testIdentifierString': name + '()'} for name in failed]}


def part(shard, ran=10, **more):
    return {'shard': shard, 'total': 40, 'expected': 10, 'ran': ran, 'failed': [], 'flaky': [], 'error': None, **more}


class Shards(unittest.TestCase):
    def test_every_class_is_in_exactly_one_shard(self):
        tests = [f'C{c}/test{n}' for c in range(9) for n in range(c + 1)]
        picked = [name for shard in range(1, 5) for name in nightly_ui.shard_classes(tests, shard, 4)]
        self.assertEqual(sorted(picked), sorted({t.split('/')[0] for t in tests}))

    def test_the_enumeration_keeps_the_target_s_tests(self):
        data = {'values': [{'enabledTests': [{'identifier': 'BlocwerkCompanionUITests/A/testOne'},
                                             {'identifier': 'Other/B/testTwo'}]}]}
        self.assertEqual(nightly_ui.parse_enumeration(data), ['A/testOne'])


class Judging(unittest.TestCase):
    def test_a_test_that_passes_again_is_flaky(self):
        got = nightly_ui.judge(3, summary(1, ['A/testOne', 'A/testTwo']), summary(1, ['A/testTwo']))
        self.assertEqual((got['flaky'], got['failed'], got['error']), (['A/testOne'], ['A/testTwo'], None))

    def test_a_retry_that_ran_too_few_clears_nothing(self):
        got = nightly_ui.judge(3, summary(1, ['A/testOne', 'A/testTwo']), summary(1))
        self.assertEqual(got['failed'], ['A/testOne', 'A/testTwo'])

    def test_no_result_and_a_crash_are_errors(self):
        self.assertTrue(nightly_ui.judge(3, {}, None)['error'])
        self.assertTrue(nightly_ui.judge(3, summary(3, result='Failed'), None)['error'])


class Verdict(unittest.TestCase):
    def test_all_four_whole_is_green(self):
        self.assertEqual(nightly_report.verdict([part(n) for n in range(1, 5)], 4), ([], [], []))

    def test_a_missing_shard_a_short_one_and_no_tests_are_red(self):
        self.assertTrue(nightly_report.verdict([part(n) for n in range(1, 4)], 4)[0])
        self.assertTrue(nightly_report.verdict([part(1, ran=9)] + [part(n) for n in range(2, 5)], 4)[0])
        self.assertTrue(nightly_report.verdict([part(n, total=0, ran=0, expected=0) for n in range(1, 5)], 4)[0])
        self.assertTrue(nightly_report.verdict([], 4)[0])

    def test_shards_that_hold_less_than_the_target_are_red(self):
        self.assertTrue(nightly_report.verdict([part(n, total=41) for n in range(1, 5)], 4)[0])

    def test_names_in_the_issue_are_plain_text(self):
        said = nightly_report.body([], ['A/test```<img>@someone'], [], 'abc', '', 'url')
        self.assertNotIn('<img>', said)
        self.assertNotIn('@someone', said)
        self.assertEqual(said.count('```'), 2)


if __name__ == '__main__':
    unittest.main()
