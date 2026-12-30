"""Nonsecret preferences on disk; optional password in Secret Service only."""
import json
import os
from pathlib import Path
import shutil
import subprocess

DEFAULTS = dict(url='http://127.0.0.1:8080', username='', interval=3, remember=True,
                notify_completed=True, hide_names=False, configured=False)


class Storage:
    def __init__(self, directory=None):
        self.directory = Path(directory) if directory else Path(os.environ.get('XDG_CONFIG_HOME') or Path.home() / '.config') / 'dms-qbittorrent'
        self.path = self.directory / 'connection.json'

    def load(self):
        try:
            data = json.loads(self.path.read_text())
            if not isinstance(data, dict):
                return dict(DEFAULTS)
            return dict(DEFAULTS, **{k: v for k, v in data.items() if k in DEFAULTS})
        except (OSError, ValueError):
            return dict(DEFAULTS)

    def save(self, config):
        self.directory.mkdir(mode=0o700, parents=True, exist_ok=True)
        data = {key: config[key] for key in DEFAULTS}
        temporary = self.path.with_suffix('.tmp')
        descriptor = os.open(temporary, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(descriptor, 'w') as output:
            json.dump(data, output, indent=2)
            output.write('\n')
        os.chmod(temporary, 0o600)
        temporary.replace(self.path)

    @staticmethod
    def secret(operation, config, password=''):
        executable = shutil.which('secret-tool')
        if not executable:
            raise RuntimeError('Install libsecret/secret-tool and unlock your keyring to remember a password.')
        command = [executable, operation]
        if operation == 'store':
            command += ['--label=DMS qBittorrent WebUI']
        command += ['application', 'dms-qbittorrent', 'server', config['url'], 'username', config['username']]
        try:
            result = subprocess.run(command, input=password if operation == 'store' else None,
                                    text=True, capture_output=True, timeout=20)
        except (OSError, subprocess.TimeoutExpired) as exc:
            raise RuntimeError('The system keyring is unavailable or locked.') from exc
        if result.returncode != 0 and operation != 'clear':
            raise RuntimeError('No saved password was found, or the keyring is locked.')
        return result.stdout.rstrip('\n') if operation == 'lookup' else ''
