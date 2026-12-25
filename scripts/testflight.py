#!/usr/bin/env python3
"""TestFlight after the upload: a build's text, its groups and Apple's beta review.

usage: testflight.py status BUILD                 what Apple says about the build, per group
       testflight.py wait BUILD                   the same every 30 s until it is processed
       testflight.py publish BUILD FILE [--dry-run]
                                                  FILE as "What to Test", the build to every group in GROUPS,
                                                  then to beta review, which the outside group needs for each build

BUILD is the number archive.sh printed. publish may be run again: what is already done is left alone.
The API key comes from ASC_ENV_FILE (default ~/.appstoreconnect/asc.env), as in upload-testflight.sh.
Neither the key nor a token is ever printed.
"""
import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request

BUNDLE_ID = 'me.zannagh.blocwerk.ios'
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
        'https://api.appstoreconnect.apple.com/v1/' + path, method=method,
        data=json.dumps(data).encode() if data else None,
        headers={'Authorization': 'Bearer ' + token(), 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            raw = response.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as error:
        sys.exit(f'error: {method} {path.split("?")[0]}: HTTP {error.code} {error.read().decode()[:600]}')


def find(number):
    app = call(f'apps?filter[bundleId]={BUNDLE_ID}')['data'][0]['id']
    builds = call(f'builds?filter[app]={app}&filter[version]={number}')['data']
    return app, builds[0] if builds else None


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


def show(number):
    app, build = find(number)
    if not build:
        print(time.strftime('%H:%M:%S'), number, 'not listed yet')
        return None
    state = build['attributes']['processingState']
    print(time.strftime('%H:%M:%S'), number, state, '| expired', build['attributes']['expired'])
    if state == 'VALID':
        detail = call(f"builds/{build['id']}/buildBetaDetail")['data']['attributes']
        print('  inside:', detail['internalBuildState'], '| outside:', detail['externalBuildState'],
              '| beta review:', review_of(build))
        for group in groups_of(app):
            print(f"  group {group['attributes']['name']}: has this build:", has_build(group, build))
    return state


def set_text(build, text, dry_run):
    for entry in call(f"builds/{build['id']}/betaBuildLocalizations")['data']:
        locale = entry['attributes']['locale']
        if (entry['attributes']['whatsNew'] or '').strip() == text:
            print(f'text {locale}: already there')
        elif dry_run:
            print(f'text {locale}: would be set')
        else:
            call(f"betaBuildLocalizations/{entry['id']}", 'PATCH',
                 {'data': {'type': 'betaBuildLocalizations', 'id': entry['id'], 'attributes': {'whatsNew': text}}})
            print(f'text {locale}: set')


def add_to_groups(app, build, dry_run):
    for group in groups_of(app):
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


def publish(number, file, dry_run):
    with open(file, encoding='utf-8') as source:
        text = source.read().strip()
    if not text:
        sys.exit(f'error: {file} is empty')
    app, build = find(number)
    if not build or build['attributes']['processingState'] != 'VALID':
        sys.exit(f'error: Apple has not processed {number} yet, run: testflight.py wait {number}')
    set_text(build, text, dry_run)
    add_to_groups(app, build, dry_run)
    submit(build, dry_run)
    show(number)


def main(arguments):
    dry_run = '--dry-run' in arguments
    rest = [a for a in arguments if a != '--dry-run']
    if len(rest) == 2 and rest[0] == 'status':
        show(rest[1])
    elif len(rest) == 2 and rest[0] == 'wait':
        while show(rest[1]) not in ('VALID', 'INVALID', 'FAILED'):
            time.sleep(30)
    elif len(rest) == 3 and rest[0] == 'publish':
        publish(rest[1], rest[2], dry_run)
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main(sys.argv[1:])
