#!/usr/bin/env python3
"""Persistent JSON-lines bridge. Credentials arrive on stdin, never argv."""
import argparse
import json
import queue
import sys
import threading
import time

from client import ApiError, Client, integer, server_url
from storage import DEFAULTS, Storage


class Bridge:
    def __init__(self, storage=None, emit=None):
        self.storage = storage or Storage()
        self.emit = emit or self.write
        self.config = self.storage.load()
        self.client = None
        self.status = 'setup'
        self.message = 'Enable qBittorrent WebUI, then connect from the Connection tab.'
        self.snapshot = None
        self.detail = None
        self.selected = ''
        self.tab = 'general'
        self.detail_visible = False
        self.popout_visible = False
        self.last_updated = 0
        self.failed_polls = 0
        self.previous = None
        self.reconnect_pending = False

    @staticmethod
    def write(value):
        print(json.dumps(value, allow_nan=False, ensure_ascii=True), flush=True)

    def state(self):
        snapshot = self.snapshot
        if snapshot is not None and not self.popout_visible:
            snapshot = {key: snapshot[key] for key in ('version', 'server', 'counts') if key in snapshot}
        self.emit(dict(type='state', status=self.status, message=self.message, config=self.config,
                       snapshot=snapshot, detail=self.detail if self.popout_visible else None,
                       last_updated=self.last_updated))

    def poll_interval(self):
        interval = max(2, int(self.config.get('interval', 3)))
        if not self.popout_visible:
            interval = max(15, interval)
        return min(60, interval * max(1, min(10, self.failed_polls)))

    def connect(self, password):
        candidate = Client(self.config['url'], self.config['username'], password)
        candidate.login()
        self.client = candidate
        self.previous = None
        self.snapshot = None
        self.detail = None
        self.status = 'connected'
        self.message = ''
        self.failed_polls = 0
        self.reconnect_pending = False

    def startup(self):
        if self.config.get('configured'):
            if self.config.get('username') and not self.config.get('remember'):
                self.message = 'Enable Remember password and connect once to reconnect automatically after DMS restarts.'
            else:
                self.reconnect_pending = True
                self.poll()
        self.state()

    def poll(self):
        if not self.client and self.reconnect_pending:
            try:
                password = self.storage.secret('lookup', self.config) if self.config.get('remember') else ''
                self.connect(password)
            except (ApiError, RuntimeError, ValueError, TypeError) as exc:
                authentication = isinstance(exc, ApiError) and exc.authentication
                self.status = 'auth_error' if authentication else 'offline'
                self.reconnect_pending = not authentication
                self.message = str(exc)
                self.failed_polls += 1
                self.state()
                return
        if not self.client or self.status == 'auth_error':
            return
        try:
            snapshot = self.client.snapshot()
            if self.previous is not None and self.config.get('notify_completed'):
                for item in snapshot['torrents']:
                    old = self.previous.get(item['hash'])
                    if old is not None and old < 1 and (item.get('progress') or 0) >= 1:
                        self.emit(dict(type='completed', name='' if self.config.get('hide_names') else item.get('name', ''), hash=item['hash']))
            self.previous = {item['hash']: item.get('progress', 0) for item in snapshot['torrents']}
            self.snapshot = snapshot
            self.status, self.message = 'connected', ''
            self.last_updated = time.time()
            self.failed_polls = 0
        except ApiError as exc:
            self.status = 'auth_error' if exc.authentication else 'offline'
            self.message = str(exc)
            self.failed_polls += 1
            self.detail = None
            self.state()
            return
        if self.popout_visible and self.detail_visible and self.selected:
            try:
                self.detail = self.client.details(self.selected, self.tab)
            except ApiError as exc:
                self.detail = dict(hash=self.selected, tab=self.tab, error=str(exc))
        self.state()

    def command(self, message):
        request_id = message.get('id', 0)
        action = message.get('action', '')
        try:
            if action == 'configure':
                self.reconnect_pending = False
                config = dict(DEFAULTS, url=server_url(message.get('url', '')),
                              username=str(message.get('username', '')).strip(),
                              interval=integer(message.get('interval', 3), 2, 60),
                              remember=message.get('remember', DEFAULTS['remember']) is True,
                              notify_completed=message.get('notify_completed') is True,
                              hide_names=message.get('hide_names') is True, configured=True)
                self.config = config
                self.client = None
                password = str(message.get('password', ''))
                if not password and config['username'] and config['remember']:
                    password = self.storage.secret('lookup', config)
                self.connect(password)
                warning = ''
                if config['remember']:
                    try:
                        self.storage.secret('store', config, password)
                    except RuntimeError as exc:
                        self.config['remember'] = False
                        warning = str(exc) + ' Connected for this session; password was not saved.'
                else:
                    # Clear only this server/user's existing keyring entry.
                    try:
                        self.storage.secret('clear', config)
                    except RuntimeError:
                        pass
                self.storage.save(self.config)
                self.poll()
                self.emit(dict(type='result', id=request_id, ok=True, message=warning or 'Connected.'))
                return
            if action == 'forget':
                self.reconnect_pending = False
                self.storage.secret('clear', self.config)
                self.config['remember'] = False
                self.storage.save(self.config)
            elif action == 'disconnect':
                self.reconnect_pending = False
                self.client = None
                self.snapshot, self.detail, self.previous = None, None, None
                self.config['configured'] = False
                self.storage.save(self.config)
                self.status, self.message = 'setup', 'Disconnected. Connect again when ready.'
            elif action == 'visibility':
                self.popout_visible = message.get('visible') is True
                if self.popout_visible:
                    self.poll()
                else:
                    self.detail = None
            elif action == 'select':
                self.selected = str(message.get('hash', ''))
                self.tab = str(message.get('tab', 'general'))
                self.detail_visible = message.get('visible') is True
                self.detail = None
                if self.client and self.status == 'connected' and self.popout_visible and self.detail_visible and self.selected:
                    self.detail = self.client.details(self.selected, self.tab)
            elif action == 'refresh':
                if self.status == 'auth_error':
                    raise ApiError('Reconnect from the Connection tab to retry authentication.')
                self.poll()
            else:
                if not self.client or self.status != 'connected':
                    raise ApiError('Connect to qBittorrent before using controls.')
                self.client.action(action, message)
                self.poll()
            self.state()
            self.emit(dict(type='result', id=request_id, ok=True, message='Done.'))
        except (ApiError, RuntimeError, OSError, ValueError, TypeError) as exc:
            if action == 'configure':
                self.status = 'setup'
                self.client = None
                self.snapshot, self.detail = None, None
                self.message = str(exc)
                self.state()
            self.emit(dict(type='result', id=request_id, ok=False, message=str(exc)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--config-dir')
    args = parser.parse_args()
    bridge = Bridge(Storage(args.config_dir))
    inbox = queue.Queue(maxsize=128)

    def read_commands():
        for line in sys.stdin:
            try:
                value = json.loads(line)
                if not isinstance(value, dict):
                    raise ValueError
                inbox.put(value)
            except ValueError:
                inbox.put({'action': '__invalid__'})
        inbox.put(None)

    threading.Thread(target=read_commands, daemon=True).start()
    bridge.startup()
    deadline = time.monotonic() + bridge.poll_interval()
    try:
        while True:
            try:
                message = inbox.get(timeout=max(0, deadline - time.monotonic()))
                if message is None:
                    return 0
                bridge.command(message)
            except queue.Empty:
                bridge.poll()
            deadline = time.monotonic() + bridge.poll_interval()
    except (BrokenPipeError, KeyboardInterrupt):
        return 0


if __name__ == '__main__':
    raise SystemExit(main())
