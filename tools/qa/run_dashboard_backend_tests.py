"""Verify dashboard and checkout API contracts using isolated local storage."""

from run_reviews_backend_tests import main


if __name__ == '__main__':
    raise SystemExit(main(test_labels=['apps.dashboard.test_api', 'apps.checkout.test_api']))
