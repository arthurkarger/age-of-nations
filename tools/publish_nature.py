"""Import a single GLB for the owner of Age of Nations. Never publish a place here."""
import json
import os
from pathlib import Path
import re
import secrets
import time
import urllib.request
import urllib.error

API = 'https://apis.roblox.com/'
MODEL = Path("assets/AON_Nature.glb")
UNIVERSE = 3974205397


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def request(url, data=None, headers=None):
    req = urllib.request.Request(url, data=data, headers=headers or {})
    try:
        with urllib.request.build_opener(NoRedirect).open(req, timeout=45) as r:
            return json.load(r)
    except urllib.error.HTTPError as exc:
        raise SystemExit(f'Roblox returned HTTP {exc.code} for {url.split("?")[0]}') from None


def permits(scopes, field, creator):
    operations = set()
    for item in scopes:
        targets = set(map(str, item.get(field + 's', [])))
        if item.get('name') in ('asset', 'assets') and targets & {'*', creator}:
            operations.update(item.get('operations', []))
    return 'write' in operations


def main():
    key = os.environ['ROBLOX_API_KEY']
    info = request(API + 'api-keys/v1/introspect', json.dumps({'apiKey': key}).encode(),
                   {'Content-Type': 'application/json'})
    if not info.get('enabled') or info.get('expired'):
        raise SystemExit('Inactive Roblox credential')
    scopes = info['scopes']
    for scope in scopes:
        name = scope.get('name', '')
        if 'asset' in name.lower() or name == 'universe-places':
            print('Roblox scope:', name, 'operations:', ','.join(scope.get('operations', [])))
    if not any(s.get('name') in ('asset', 'assets') and 'write' in s.get('operations', []) for s in scopes):
        raise SystemExit('Missing asset:write. No model uploaded.')
    place = request(API + 'universes/v1/places/11105591399/universe')
    if int(place.get('universeId', 0)) != UNIVERSE:
        raise SystemExit('Unexpected universe or place')
    universe = request(API + f'cloud/v2/universes/{UNIVERSE}', headers={'x-api-key': key})
    owner_path = universe.get('creator', '')
    if not owner_path:
        owner_path = universe.get('owner', '')
    if isinstance(owner_path, dict):
        owner_path = owner_path.get('path') or owner_path.get('user') or owner_path.get('group') or ''
    if not owner_path:
        for k in ('creatorUser', 'creatorGroup', 'user', 'group'):
            candidate = universe.get(k)
            if isinstance(candidate, str) and re.fullmatch(r'(users|groups)/[0-9]+', candidate):
                owner_path = candidate
                break
    if not owner_path:
        print('Universe response fields:', ','.join(sorted(universe.keys())))
    if not isinstance(owner_path, str) or not re.fullmatch(r'(users|groups)/[0-9]+', owner_path):
        raise SystemExit('Could not verify experience owner from Open Cloud')
    kind, creator = owner_path.split('/')
    field = {'users': 'userId', 'groups': 'groupId'}[kind]
    if not permits(scopes, field, creator):
        raise SystemExit('Missing asset:write for the experience owner')
    print('Model permissions confirmed for the owner of Age of Nations.')
    if not MODEL.exists():
        print('Preflight only. No model in this revision.')
        return
    blob = MODEL.read_bytes()
    if not blob.startswith(b'glTF') or len(blob) > 20_000_000:
        raise SystemExit('Invalid GLB')
    metadata = {'assetType': 'Model', 'displayName': 'Age of Nations - Bosques e cavalaria',
                'description': 'Modelos do vale, animais e equipamentos do Age of Nations.',
                'creationContext': {'creator': {field: creator}}}
    boundary = secrets.token_hex(24)
    body = (f'--{boundary}\r\nContent-Disposition: form-data; name="request"\r\n'
            f'Content-Type: application/json\r\n\r\n{json.dumps(metadata)}\r\n'
            f'--{boundary}\r\nContent-Disposition: form-data; name="fileContent"; filename="AON_Nature.glb"\r\n'
            'Content-Type: model/gltf-binary\r\n\r\n').encode() + blob + f'\r\n--{boundary}--\r\n'.encode()
    headers = {'x-api-key': key}
    op = request(API + 'assets/v1/assets', body,
                 {**headers, 'Content-Type': 'multipart/form-data; boundary=' + boundary})
    path = op['path']
    if not re.fullmatch(r'operations/[a-zA-Z0-9_-]+', path):
        raise SystemExit('Invalid operation path')
    for _ in range(48):
        if op.get('done'):
            if 'error' in op:
                message = str(op['error'].get('message', '')).replace(key, '[redacted]')
                message = re.sub(r'https?://\S+', '[link]', message)
                raise SystemExit('Model import failed, code ' + str(op['error'].get('code')) + ' ' +
                                 ' '.join(message.split())[:360])
            result = op['response']
            print('AON nature model ID', int(result['assetId']))
            print('Moderation', result.get('moderationResult', {}).get('moderationState', 'unknown'))
            return
        time.sleep(5)
        op = request(API + 'assets/v1/' + path, headers=headers)
    raise SystemExit('Import still processing. Check Creator Hub before retrying.')


if __name__ == '__main__':
    main()
