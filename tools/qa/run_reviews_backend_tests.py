"""Run review API tests against an isolated local Django database, never PWS."""

import argparse
import os
from pathlib import Path
import sys
import tempfile


def main(*, test_labels=None):
    parser = argparse.ArgumentParser(description='Run API tests on isolated local Django storage.')
    parser.add_argument('--backend-dir', required=True, type=Path)
    args = parser.parse_args()
    backend = args.backend_dir.resolve(strict=True)
    if not (backend / 'BhumiLestari' / 'settings.py').is_file():
        parser.error('Expected the BhumiLestari Django backend checkout.')
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(backend))
    sys.path.insert(0, str(Path(__file__).parent))
    os.environ['DJANGO_SETTINGS_MODULE'] = 'BhumiLestari.settings'

    import django
    from django.conf import settings

    # Override before django.setup or test discovery can open any connection.
    settings.DATABASES = {'default': {
        'ENGINE': 'django.db.backends.sqlite3', 'NAME': ':memory:',
        'TEST': {'NAME': ':memory:'},
    }}
    settings.CACHES = {'default': {
        'BACKEND': 'django.core.cache.backends.locmem.LocMemCache',
    }}
    settings.EMAIL_BACKEND = 'django.core.mail.backends.locmem.EmailBackend'
    # Fast, deterministic hashes are confined to this test process.
    settings.PASSWORD_HASHERS = ['django.contrib.auth.hashers.MD5PasswordHasher']
    settings.STORAGES = {
        'default': {'BACKEND': 'django.core.files.storage.FileSystemStorage'},
        'staticfiles': {'BACKEND': 'django.contrib.staticfiles.storage.StaticFilesStorage'},
    }
    with tempfile.TemporaryDirectory(prefix='bhumi-review-qa-') as media:
        settings.MEDIA_ROOT = media
        django.setup()
        from django.test.runner import DiscoverRunner

        print('Isolated QA: in-memory SQLite, temporary media, local cache/email.')
        failures = DiscoverRunner(verbosity=2, interactive=False).run_tests(test_labels or [
            'apps.reviews.test_api', 'reviews_backend_roles',
        ])
    return int(bool(failures))


if __name__ == '__main__':
    raise SystemExit(main())
