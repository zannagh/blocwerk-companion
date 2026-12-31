import contextlib
import io
import unittest
from unittest.mock import patch
from urllib.parse import parse_qs, urlsplit

import testflight


APP = {'id': 'app-id', 'attributes': {'bundleId': testflight.BUNDLE_ID}}


def build(number, id='build-id', **attributes):
    return {'id': id, 'attributes': {'version': number, **attributes}}


class TestFlightLookups(unittest.TestCase):
    def setUp(self):
        stub = patch.object(testflight, 'call', side_effect=AssertionError('unexpected API call'))
        self.api = stub.start()
        self.addCleanup(stub.stop)

    def reply(self, *pages):
        self.api.side_effect = [{'data': [APP]}, *pages]

    def filters(self):
        path = self.api.call_args_list[1].args[0]
        return parse_qs(urlsplit(path).query)

    def test_find_matches_the_version_and_number(self):
        selected = build('1')
        self.reply({'data': [selected]})
        self.assertEqual(testflight.find('0.3.0', '1'), ('app-id', selected))
        self.assertEqual(self.filters(), {
            'filter[app]': ['app-id'],
            'filter[preReleaseVersion.version]': ['0.3.0'],
            'filter[version]': ['1'],
            'limit': ['2'],
        })

    def test_find_legacy_timestamp_build(self):
        selected = build('202612302125')
        self.reply({'data': [selected]})
        self.assertEqual(testflight.find('0.2', '202612302125'), ('app-id', selected))
        self.assertEqual(self.filters()['filter[preReleaseVersion.version]'], ['0.2'])

    def test_status_refuses_missing_build(self):
        self.reply({'data': []})
        with self.assertRaisesRegex(SystemExit, 'lists no build'):
            testflight.main(['status', '0.3.0', '1'])

    def test_find_refuses_ambiguous_or_mismatched_results(self):
        for result in (
            {'data': [build('1'), build('1', 'other')]},
            {'data': [build('1')], 'links': {'next': 'more'}},
            {'data': [build('2')]},
        ):
            with self.subTest(result=result):
                self.reply(result)
                with self.assertRaisesRegex(SystemExit, 'exactly one matching build'):
                    testflight.find('0.3.0', '1')

    def test_invalid_arguments_fail_before_api_lookup(self):
        for version, number in [('0.03.0', '1'), ('0.3', '1'), ('0.3.0', '¹'), ('0.3.0', '0')]:
            with self.subTest(version=version, number=number), self.assertRaises(SystemExit):
                testflight.find(version, number)
        self.api.assert_not_called()

    def test_next_prints_one_for_a_new_version(self):
        self.reply({'data': []})
        with contextlib.redirect_stdout(io.StringIO()) as output:
            testflight.main(['next', '0.3.0'])
        self.assertEqual(output.getvalue(), '1\n')
        self.assertEqual(self.filters()['filter[preReleaseVersion.version]'], ['0.3.0'])
        self.assertNotIn('filter[version]', self.filters())

    def test_next_compares_numbers_across_all_pages(self):
        self.reply(
            {'data': [build('9')], 'links': {'next': testflight.API_BASE + 'builds?cursor=more'}},
            {'data': [build('10', expired=True), build('2')]},
        )
        self.assertEqual(testflight.next_build('0.3.0'), 11)
        self.api.assert_called_with('builds?cursor=more')

    def test_publish_refuses_older_id_even_when_number_matches(self):
        selected = build('1', 'older-id', processingState='VALID', expired=False)
        self.reply({'data': [selected]}, {'data': [build('1', 'newest-id')]})
        with patch('builtins.open', return_value=io.StringIO('Release notes')):
            with self.assertRaisesRegex(SystemExit, 'not the newest build'):
                testflight.main(['publish', '0.3.0', '1', 'notes.txt', '--dry-run'])
        self.api.assert_called_with('builds?filter[app]=app-id&sort=-uploadedDate&limit=1')

    def test_wait_retries_missing_build(self):
        self.reply(
            {'data': []},
            {'data': [APP]},
            {'data': [build('1', processingState='FAILED', expired=False)]},
        )
        with patch.object(testflight.time, 'sleep') as sleep, contextlib.redirect_stdout(io.StringIO()) as output:
            testflight.main(['wait', '0.3.0', '1'])
        sleep.assert_called_once_with(30)
        self.assertIn('0.3.0 (1) not listed yet', output.getvalue())
        self.assertIn('0.3.0 (1) FAILED', output.getvalue())
