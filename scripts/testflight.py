#!/usr/bin/python3
"""TestFlight after the upload: a build's text, its groups and Apple's beta review.

usage: testflight.py status VERSION BUILD         what Apple says about the build, per group
       testflight.py wait VERSION BUILD           the same every 30 s until it is processed
       testflight.py next VERSION                 the next build number for this version
       testflight.py publish VERSION BUILD FILE [--dry-run] [--older]
                                                  FILE as "What to Test", the build to every group in GROUPS,
                                                  then to beta review, which the outside group needs for each build

VERSION and BUILD are the pair archive.sh printed, for example 0.3.0 1. The legacy 0.2 version also works.
publish may be run again: what is already done is left alone. It ends with an
error unless Apple shows the text, every group and the review afterwards. It refuses an expired build, and one that
is not the newest unless --older is given.
The API key comes from ASC_ENV_FILE (default ~/.appstoreconnect/asc.env), as in upload-testflight.sh.
Neither the key nor a token is ever printed.
"""
import base64
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

BUNDLE_ID = 'me.zannagh.blocwerk.ios'
API_BASE = 'https://api.appstoreconnect.apple.com/v1/'
VERSION_PATTERN = re.compile(r'(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}')
BUILD_PATTERN = re.compile(r'[1-9][0-9]*')
# Every new build goes to all of these.
GROUPS = ('Me', 'Blocwerk Testers')
IN_REVIEW = ('WAITING_FOR_REVIEW', 'IN_REVIEW', 'APPROVED')


def settings():
    values = {}
    path = os.environ.get('ASC_ENV_FILE', os.path.expanduser('~/.appstoreconnect/asc.env'))
    with open(path, encoding='utf-8') as lines:
        for line in lines:
            if '=' in line and not line.startswith('#'):
                name, value = line.strip().split('=', 1)
                values[name] = value
    return values


def b64(raw):
    return base64.urlsafe_b64encode(raw).rstrip(b'=')


def token():
    """A token of ten minutes, signed by openssl: Apple wants the two numbers bare, openssl wraps them (DER)."""
    env, now = settings(), int(time.time())
    head = b64(json.dumps({'alg': 'ES256', 'kid': env['ASC_KEY_ID'], 'typ': 'JWT'}).encode())
    body = b64(json.dumps({'iss': env['ASC_ISSUER_ID'], 'iat': now, 'exp': now + 600,
                           'aud': 'appstoreconnect-v1'}).encode())
    der = subprocess.run(['/usr/bin/openssl', 'dgst', '-sha256', '-sign', env['ASC_KEY_PATH']],
                         input=head + b'.' + body, capture_output=True, check=True).stdout
    at, numbers = 2, []
    for _ in range(2):
        length = der[at + 1]
        numbers.append(der[at + 2:at + 2 + length].lstrip(b'\0').rjust(32, b'\0'))
        at += 2 + length
    return (head + b'.' + body + b'.' + b64(b''.join(numbers))).decode()


def call(path, method='GET', data=None):
    request = urllib.request.Request(
        API_BASE + path, method=method,
        data=json.dumps(data).encode() if data else None,
        headers={'Authorization': 'Bearer ' + token(), 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            raw = response.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as error:
        sys.exit(f'error: {method} {path.split("?")[0]}: HTTP {error.code} {error.read().decode()[:600]}')


def validate_version(version):
    if version != '0.2' and not VERSION_PATTERN.fullmatch(version):
        sys.exit(f'error: {version!r} must be MAJOR.MINOR.PATCH (or legacy 0.2)')


def app_id():
    apps = [a for a in call(f'apps?filter[bundleId]={BUNDLE_ID}')['data'] if a['attributes']['bundleId'] == BUNDLE_ID]
    if len(apps) != 1:
        sys.exit(f'error: {len(apps)} apps with the bundle id {BUNDLE_ID}')
    return apps[0]['id']


def builds_path(app, version):
    return f'builds?filter[app]={app}&filter[preReleaseVersion.version]={version}'


class BuildNotListed(SystemExit):
    """A missing build can be retried by wait while Apple processes the upload."""


def find(version, number):
    """Return the app id and the single build matching the requested version and number."""
    validate_version(version)
    if not BUILD_PATTERN.fullmatch(number):
        sys.exit(f'error: {number!r} must be a positive integer build number')
    app = app_id()
    result = call(f'{builds_path(app, version)}&filter[version]={number}&limit=2')
    builds = result['data']
    if not builds:
        raise BuildNotListed(f'error: Apple lists no build for {version} ({number}) yet')
    if len(builds) != 1 or result.get('links', {}).get('next') or builds[0]['attributes']['version'] != number:
        sys.exit(f'error: Apple did not return exactly one matching build for {version} ({number})')
    return app, builds[0]


def next_build(version):
    validate_version(version)
    path = f'{builds_path(app_id(), version)}&limit=200'
    highest = 0
    while path:
        result = call(path)
        for build in result['data']:
            number = build['attributes']['version']
            if not BUILD_PATTERN.fullmatch(number):
                sys.exit(f'error: Apple lists an invalid build number {number!r} for {version}')
            highest = max(highest, int(number))
        next_url = result.get('links', {}).get('next')
        if next_url and not next_url.startswith(API_BASE):
            sys.exit('error: Apple returned an unexpected pagination URL')
        path = next_url[len(API_BASE):] if next_url else None
    return highest + 1


def newest(app):
    builds = call(f'builds?filter[app]={app}&sort=-uploadedDate&limit=1')['data']
    if len(builds) != 1:
        sys.exit('error: Apple did not return the newest build')
    return builds[0]['id']


def groups_of(app):
    """The groups of GROUPS by name. One that is missing or renamed stops the script, so no group is left out unseen."""
    found = {g['attributes']['name']: g for g in call(f'apps/{app}/betaGroups?limit=200')['data']}
    missing = [name for name in GROUPS if name not in found]
    if missing:
        sys.exit(f'error: no TestFlight group named {", ".join(missing)}; there are: {", ".join(found)}')
    return [found[name] for name in GROUPS]


def has_build(group, build):
    if group['attributes'].get('hasAccessToAllBuilds'):
        return True
    return any(b['id'] == build['id'] for b in call(f"betaGroups/{group['id']}/builds?limit=200")['data'])


def review_of(build):
    submission = call(f"builds/{build['id']}/betaAppReviewSubmission").get('data')
    return submission['attributes']['betaReviewState'] if submission else None


def show(version, number):
    app, build = find(version, number)
    state = build['attributes']['processingState']
    print(time.strftime('%H:%M:%S'), f'{version} ({number})', state, '| expired', build['attributes']['expired'])
    if state == 'VALID':
        detail = call(f"builds/{build['id']}/buildBetaDetail")['data']['attributes']
        print('  inside:', detail['internalBuildState'], '| outside:', detail['externalBuildState'],
              '| beta review:', review_of(build), '| testers are told:', detail.get('autoNotifyEnabled'))
        for group in groups_of(app):
            print(f"  group {group['attributes']['name']}: has this build:", has_build(group, build))
    return state


def wait(version, number):
    while True:
        try:
            if show(version, number) in ('VALID', 'INVALID', 'FAILED'):
                return
        except BuildNotListed:
            print(time.strftime('%H:%M:%S'), f'{version} ({number})', 'not listed yet')
        time.sleep(30)


def texts_of(build):
    return call(f"builds/{build['id']}/betaBuildLocalizations")['data']


def set_text(build, text, dry_run):
    entries = texts_of(build)
    if not entries:
        sys.exit('error: the build has no "What to Test" entry in any language, add one in App Store Connect')
    for entry in entries:
        locale = entry['attributes']['locale']
        if (entry['attributes']['whatsNew'] or '').strip() == text:
            print(f'text {locale}: already there')
        elif dry_run:
            print(f'text {locale}: would be set')
        else:
            call(f"betaBuildLocalizations/{entry['id']}", 'PATCH',
                 {'data': {'type': 'betaBuildLocalizations', 'id': entry['id'], 'attributes': {'whatsNew': text}}})
            print(f'text {locale}: set')


def add_to_groups(groups, build, dry_run):
    for group in groups:
        name = group['attributes']['name']
        if has_build(group, build):
            print(f'group {name}: already has it')
        elif dry_run:
            print(f'group {name}: would get it')
        else:
            call(f"betaGroups/{group['id']}/relationships/builds", 'POST',
                 {'data': [{'type': 'builds', 'id': build['id']}]})
            print(f'group {name}: added')


def submit(build, dry_run):
    state = review_of(build)
    if state in IN_REVIEW:
        print('beta review: already', state)
    elif dry_run:
        print('beta review: would be asked for')
    else:
        call('betaAppReviewSubmissions', 'POST', {'data': {
            'type': 'betaAppReviewSubmissions',
            'relationships': {'build': {'data': {'type': 'builds', 'id': build['id']}}}}})
        print('beta review: asked for')


def left_undone(groups, build, text):
    undone = [f'the text ({e["attributes"]["locale"]})' for e in texts_of(build)
              if (e['attributes']['whatsNew'] or '').strip() != text]
    undone += [f'group {g["attributes"]["name"]}' for g in groups if not has_build(g, build)]
    if review_of(build) not in IN_REVIEW:
        undone.append('beta review')
    return undone


def check(groups, build, text):
    """Reads everything back. Apple can lag behind its own answer, so it looks up to six times."""
    for attempt in range(6):
        undone = left_undone(groups, build, text)
        if not undone:
            print('checked: text, groups and review are as they should be')
            return
        if attempt < 5:
            time.sleep(5)
    sys.exit(f'error: Apple does not show: {", ".join(undone)}')


def publish(version, number, file, dry_run, older):
    with open(file, encoding='utf-8') as source:
        text = source.read().strip()
    if not text:
        sys.exit(f'error: {file} is empty')
    app, build = find(version, number)
    label = f'{version} ({number})'
    if build['attributes']['processingState'] != 'VALID':
        sys.exit(f'error: Apple has not processed {label} yet, run: testflight.py wait {version} {number}')
    if build['attributes']['expired']:
        sys.exit(f'error: build {label} has expired')
    if not older and newest(app) != build['id']:
        sys.exit(f'error: {label} is not the newest build. Use --older to publish it anyway')
    print('build', label, 'uploaded', build['attributes']['uploadedDate'])
    groups = groups_of(app)
    set_text(build, text, dry_run)
    add_to_groups(groups, build, dry_run)
    submit(build, dry_run)
    if not dry_run:
        check(groups, build, text)


def main(arguments):
    options = [a for a in arguments if a.startswith('--')]
    rest = [a for a in arguments if not a.startswith('--')]
    if set(options) - {'--dry-run', '--older'}:
        sys.exit(__doc__)
    if len(rest) == 3 and rest[0] == 'status' and not options:
        show(rest[1], rest[2])
    elif len(rest) == 3 and rest[0] == 'wait' and not options:
        wait(rest[1], rest[2])
    elif len(rest) == 2 and rest[0] == 'next' and not options:
        print(next_build(rest[1]))
    elif len(rest) == 4 and rest[0] == 'publish':
        publish(rest[1], rest[2], rest[3], '--dry-run' in options, '--older' in options)
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main(sys.argv[1:])
