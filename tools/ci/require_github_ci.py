"""Release gate: require successful GitHub CI for the exact checked-out main SHA."""

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen

REPOSITORY = "PBP-E-Kelompok-08/BhumiLestari-Mobile"
REQUIRED_JOBS = {"Analyze and test", "Build Android APK"}


class GateError(Exception):
    pass


def select_main_run(runs, sha):
    candidates = [
        run for run in runs
        if run.get("head_sha") == sha
        and run.get("head_branch") == "main"
        and run.get("event") == "push"
    ]
    if not candidates:
        raise GateError("No GitHub CI push run on main for this SHA. Merge and wait for CI first.")
    latest = max(candidates, key=lambda run: run["id"])
    if latest.get("status") != "completed" or latest.get("conclusion") != "success":
        raise GateError("The latest GitHub CI run for this main SHA has not completed successfully.")
    return latest


def verify_jobs(jobs):
    for name in REQUIRED_JOBS:
        matches = [job for job in jobs if job.get("name") == name]
        if not matches or any(
            job.get("status") != "completed" or job.get("conclusion") != "success"
            for job in matches
        ):
            raise GateError(f"Required GitHub CI job is missing or not successful: {name}")


def fetch_json(path):
    headers = {"Accept": "application/vnd.github+json", "User-Agent": "BhumiLestari-Bitrise"}
    token = os.environ.get("GITHUB_TOKEN")
    if token:
        headers["Authorization"] = f"Bearer {token}"
    request = Request(f"https://api.github.com/repos/{REPOSITORY}/{path}", headers=headers)
    with urlopen(request, timeout=30) as response:
        return json.load(response)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sha", help="Defaults to the checked-out Git HEAD.")
    parser.add_argument("--output", type=Path, help="Write the successful CI evidence as JSON.")
    args = parser.parse_args()
    try:
        sha = args.sha or subprocess.check_output(
            ["git", "rev-parse", "HEAD"], text=True
        ).strip()
        if not re.fullmatch(r"[0-9a-f]{40}", sha):
            raise GateError("Expected a full 40-character Git commit SHA.")
        query = urlencode({"head_sha": sha, "per_page": 100})
        runs = fetch_json(f"actions/workflows/main.yaml/runs?{query}")["workflow_runs"]
        run = select_main_run(runs, sha)
        jobs = fetch_json(f"actions/runs/{run['id']}/jobs?filter=latest&per_page=100")["jobs"]
        verify_jobs(jobs)
        evidence = {"repository": REPOSITORY, "sha": sha, "github_ci_url": run["html_url"],
                    "required_jobs": sorted(REQUIRED_JOBS), "conclusion": "success"}
        if args.output:
            args.output.parent.mkdir(parents=True, exist_ok=True)
            args.output.write_text(json.dumps(evidence, indent=2) + "\n", encoding="utf-8")
        print(f"Verified Windows tests and APK build for {sha}: {run['html_url']}")
    except HTTPError as error:
        print(f"GitHub CI gate could not query GitHub (HTTP {error.code}). Check API quota/access.", file=sys.stderr)
        return 1
    except (GateError, URLError, OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        print(f"GitHub CI gate blocked: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
