"""qBittorrent WebUI v2 transport, state synchronization and validated controls."""
import http.cookiejar
import json
import math
import re
import ssl
from urllib import error, parse, request


class ApiError(Exception):
    def __init__(self, message, status=0, authentication=False):
        super().__init__(message)
        self.status = status
        self.authentication = authentication


class NoRedirect(request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


def server_url(value):
    value = str(value).strip().rstrip('/')
    try:
        parts = parse.urlsplit(value)
        port = parts.port
    except ValueError as exc:
        raise ApiError('Invalid server address.') from exc
    if (parts.scheme not in ('http', 'https') or not parts.hostname
            or parts.username is not None or parts.password is not None
            or parts.query or parts.fragment or any(c.isspace() for c in value)):
        raise ApiError('Use an http(s) server URL without credentials, query parameters or fragments.')
    if port is not None and not 1 <= port <= 65535:
        raise ApiError('Invalid server port.')
    return value


def torrent_hash(value):
    value = str(value)
    if not re.fullmatch(r'[a-fA-F0-9]{40}|[a-fA-F0-9]{64}', value):
        raise ApiError('Select a valid torrent first.')
    return value


def integer(value, minimum=0, maximum=2**53 - 1):
    try:
        result = int(value)
        if str(result) != str(value).strip() and not isinstance(value, int):
            raise ValueError
        if not minimum <= result <= maximum:
            raise ValueError
        return result
    except (ValueError, TypeError, OverflowError) as exc:
        raise ApiError('Enter a whole number between %s and %s.' % (minimum, maximum)) from exc


def ratio(value):
    try:
        result = float(value)
        if not math.isfinite(result) or (result < 0 and result not in (-1, -2)):
            raise ValueError
        return result
    except (ValueError, TypeError, OverflowError) as exc:
        raise ApiError('Ratio must be nonnegative, -1 (unlimited), or -2 (global).') from exc


def clean_text(value, maximum=4096):
    text = str(value).strip()
    if len(text) > maximum or '\x00' in text:
        raise ApiError('Text is too long or contains an invalid character.')
    return text


class Client:
    def __init__(self, url, username='', password='', timeout=8):
        self.url = server_url(url)
        self.username, self.password = username, password
        self.timeout = timeout
        parts = parse.urlsplit(self.url)
        self.origin = '%s://%s' % (parts.scheme, parts.netloc)
        self.cookies = http.cookiejar.CookieJar()
        self.opener = request.build_opener(request.ProxyHandler({}), NoRedirect(),
                                          request.HTTPCookieProcessor(self.cookies),
                                          request.HTTPSHandler(context=ssl.create_default_context()))
        self.version = ''
        self.major = 5
        self.rid = 0
        self.torrents = {}
        self.server = {}
        self.categories = {}
        self.tags = []
        self.logged_in = False

    def call(self, endpoint, params=None, post=False, as_json=True, multipart=None, retry=True):
        url = self.url + '/api/v2/' + endpoint
        headers = {'Referer': self.url + '/', 'Origin': self.origin,
                   'User-Agent': 'DMS-qBit-Control/1.0'}
        data = None
        if multipart is not None:
            data, headers['Content-Type'] = multipart
        elif post:
            data = parse.urlencode(params or {}).encode()
            headers['Content-Type'] = 'application/x-www-form-urlencoded'
        elif params:
            url += '?' + parse.urlencode(params)
        try:
            with self.opener.open(request.Request(url, data=data, headers=headers), timeout=self.timeout) as response:
                body = response.read().decode('utf-8')
        except error.HTTPError as exc:
            exc.close()
            if exc.code in (401, 403) and endpoint != 'auth/login' and retry and self.logged_in:
                self.logged_in = False
                self.login()
                if endpoint == 'sync/maindata':
                    params = {'rid': 0}
                return self.call(endpoint, params, post, as_json, multipart, retry=False)
            messages = {400: 'qBittorrent rejected the parameters.', 401: 'Authentication failed.',
                        403: 'Access denied. Check credentials, WebUI host/CSRF settings, or an IP ban.',
                        404: 'Endpoint or torrent not found.', 409: 'Operation unavailable for this torrent or server configuration.'}
            raise ApiError(messages.get(exc.code, 'qBittorrent returned HTTP %s.' % exc.code),
                           exc.code, exc.code in (401, 403)) from exc
        except (error.URLError, TimeoutError, OSError) as exc:
            raise ApiError('Cannot reach qBittorrent. Check WebUI setting') from exc
        if not as_json:
            if body.strip() in ('Fails.', 'Fail.'):
                raise ApiError('Login failed. Check the WebUI username and password.' if endpoint == 'auth/login'
                               else 'qBittorrent could not complete the request.', authentication=endpoint == 'auth/login')
            return body.strip()
        try:
            return json.loads(body)
        except (ValueError, TypeError) as exc:
            raise ApiError('Expected qBittorrent API data. Check the server address and reverse-proxy path.') from exc

    def login(self):
        self.logged_in = False
        # Localhost authentication bypass is supported when explicitly configured in qBittorrent.
        if self.username or self.password:
            result = self.call('auth/login', {'username': self.username, 'password': self.password},
                               post=True, as_json=False, retry=False)
            if result not in ('Ok.', ''):
                raise ApiError('Login failed. Check the WebUI username and password.', authentication=True)
        self.version = self.call('app/version', as_json=False, retry=False)
        match = re.match(r'v?(\d+)\.', self.version)
        if not match or int(match.group(1)) < 4:
            raise ApiError('This server does not report a supported qBittorrent version (4.6+ or 5.x).')
        self.major = int(match.group(1))
        self.logged_in = True
        self.rid = 0
        self.torrents.clear()
        self.server.clear()

    def snapshot(self):
        patch = self.call('sync/maindata', {'rid': self.rid})
        if not isinstance(patch, dict):
            raise ApiError('Invalid main-data response.')
        if patch.get('full_update'):
            self.torrents, self.server, self.categories, self.tags = {}, {}, {}, []
        for key, values in patch.get('torrents', {}).items():
            self.torrents.setdefault(key, {'hash': key}).update(values)
        for key in patch.get('torrents_removed', []):
            self.torrents.pop(key, None)
        self.server.update(patch.get('server_state', {}))
        self.categories.update(patch.get('categories', {}))
        for key in patch.get('categories_removed', []):
            self.categories.pop(key, None)
        self.tags = sorted(set(self.tags).union(patch.get('tags', [])).difference(patch.get('tags_removed', [])))
        self.rid = patch.get('rid', self.rid)
        rows = list(self.torrents.values())
        seeding = {'uploading', 'stalledUP', 'forcedUP'}
        downloading = {'downloading', 'stalledDL', 'metaDL', 'queuedDL', 'forcedDL', 'forcedMetaDL'}
        counts = dict(total=len(rows), downloading=0, seeding=0, uploading=0, stopped=0, queued=0, stalled=0, errors=0)
        for row in rows:
            state = row.get('state', '')
            counts['downloading'] += state in downloading
            counts['seeding'] += state in seeding
            counts['uploading'] += (row.get('upspeed') or 0) > 0
            counts['stopped'] += state.startswith(('paused', 'stopped'))
            counts['queued'] += state.startswith('queued')
            counts['stalled'] += state.startswith('stalled')
            counts['errors'] += state in ('error', 'missingFiles', 'unknown')
        return dict(version=self.version, torrents=rows, server=dict(self.server), counts=counts,
                    categories=dict(self.categories), tags=list(self.tags))

    def details(self, hash_value, tab):
        hash_value = torrent_hash(hash_value)
        params = {'hash': hash_value}
        if tab == 'peers':
            data = self.call('sync/torrentPeers', dict(params, rid=0))
            return dict(hash=hash_value, tab=tab, peers=[dict(value, id=key) for key, value in data.get('peers', {}).items()],
                        show_flags=data.get('show_flags', False))
        endpoint = {'general': 'properties', 'files': 'files', 'trackers': 'trackers'}.get(tab)
        if endpoint is None:
            raise ApiError('Unknown details tab.')
        return dict(hash=hash_value, tab=tab, data=self.call('torrents/' + endpoint, params))

    def action(self, action, data):
        # Only these explicitly supported operations can be requested by the UI.
        if action == 'add':
            links = [line.strip() for line in str(data.get('urls', '')).splitlines() if line.strip()]
            if not links or len(links) > 100:
                raise ApiError('Enter between 1 and 100 magnet or torrent URLs, one per line.')
            for link in links:
                scheme = parse.urlsplit(link).scheme.lower()
                if scheme not in ('magnet', 'http', 'https'):
                    raise ApiError('Only magnet, http and https links are supported.')
            params = {'urls': '\n'.join(links), 'savepath': clean_text(data.get('savepath', '')),
                      'category': clean_text(data.get('category', '')), 'tags': clean_text(data.get('tags', ''))}
            params['stopped' if self.major >= 5 else 'paused'] = 'true' if data.get('stopped') is True else 'false'
            return self.call('torrents/add', params, post=True, as_json=False)
        if action == 'add_file':
            from pathlib import Path
            path = Path(str(data.get('path', ''))).expanduser()
            if path.suffix.lower() != '.torrent' or not path.is_file() or path.stat().st_size > 16 * 1024 * 1024:
                raise ApiError('Choose an existing .torrent file smaller than 16 MiB on this computer.')
            boundary = 'DMSQbitFileBoundary7d49a'
            body = ('--' + boundary + '\r\nContent-Disposition: form-data; name="torrents"; filename="upload.torrent"\r\nContent-Type: application/x-bittorrent\r\n\r\n').encode()
            body += path.read_bytes() + ('\r\n--' + boundary + '--\r\n').encode()
            return self.call('torrents/add', post=True, as_json=False, multipart=(body, 'multipart/form-data; boundary=' + boundary))
        if action == 'global_limits':
            for field, method in [('download', 'setDownloadLimit'), ('upload', 'setUploadLimit')]:
                integer(data.get(field, 0))
            for field, method in [('download', 'setDownloadLimit'), ('upload', 'setUploadLimit')]:
                self.call('transfer/' + method, {'limit': integer(data.get(field, 0))}, post=True, as_json=False)
            return
        if action == 'alternative_limits':
            enabled = data.get('enabled')
            if not isinstance(enabled, bool):
                raise ApiError('Alternative-limit state must be true or false.')
            current = self.call('transfer/speedLimitsMode')
            if bool(current) != enabled:
                self.call('transfer/toggleSpeedLimitsMode', post=True, as_json=False)
            return
        hashes = data.get('hashes', '')
        if hashes == 'all':
            if action not in ('start', 'stop'):
                raise ApiError('This action requires a single selected torrent.')
        else:
            hashes = torrent_hash(hashes)
        params = {'hashes': hashes}
        simple = {'start': 'start' if self.major >= 5 else 'resume', 'stop': 'stop' if self.major >= 5 else 'pause',
                  'recheck': 'recheck', 'reannounce': 'reannounce', 'queue_up': 'increasePrio', 'queue_down': 'decreasePrio',
                  'sequential': 'toggleSequentialDownload', 'first_last': 'toggleFirstLastPiecePrio'}
        if action in simple:
            endpoint = simple[action]
        elif action == 'remove':
            if data.get('confirm_hash') != hashes:
                raise ApiError('Confirm removal of this torrent first.')
            endpoint = 'delete'
            params['deleteFiles'] = 'true' if data.get('delete_files') is True else 'false'
        elif action == 'force_start':
            endpoint = 'setForceStart'
            params['value'] = 'true' if data.get('enabled') is True else 'false'
        elif action in ('rename', 'location', 'category', 'tags_add', 'tags_remove'):
            endpoint, field = {'rename': ('rename', 'name'), 'location': ('setLocation', 'location'),
                               'category': ('setCategory', 'category'), 'tags_add': ('addTags', 'tags'),
                               'tags_remove': ('removeTags', 'tags')}[action]
            params[field] = clean_text(data.get('value', ''))
            if action in ('rename', 'location') and not params[field]:
                raise ApiError('Enter a nonempty value.')
            if action == 'rename':
                params = {'hash': hashes, 'name': params['name']}
        elif action == 'torrent_limits':
            download, upload = integer(data.get('download', 0)), integer(data.get('upload', 0))
            self.call('torrents/setDownloadLimit', dict(params, limit=download), post=True, as_json=False)
            self.call('torrents/setUploadLimit', dict(params, limit=upload), post=True, as_json=False)
            return
        elif action == 'share_limits':
            endpoint = 'setShareLimits'
            params.update(ratioLimit=ratio(data.get('ratio', -2)),
                          seedingTimeLimit=integer(data.get('minutes', -2), -2),
                          inactiveSeedingTimeLimit=integer(data.get('inactive_minutes', -2), -2))
        elif action == 'file_priority':
            endpoint = 'filePrio'
            priority = integer(data.get('priority'), 0, 7)
            if priority not in (0, 1, 6, 7):
                raise ApiError('Unsupported file priority.')
            params = {'hash': hashes, 'id': integer(data.get('file_id')), 'priority': priority}
        else:
            raise ApiError('Unsupported action.')
        return self.call('torrents/' + endpoint, params, post=True, as_json=False)
