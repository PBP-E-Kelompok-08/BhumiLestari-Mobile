import unittest

from require_github_ci import GateError, select_main_run, verify_jobs


class ReleaseGateTest(unittest.TestCase):
    sha = "a" * 40

    def run_data(self, **overrides):
        return {"id": 10, "head_sha": self.sha, "head_branch": "main", "event": "push",
                "status": "completed", "conclusion": "success", **overrides}

    def test_accepts_exact_main_commit_and_both_successful_jobs(self):
        self.assertEqual(select_main_run([self.run_data()], self.sha)["id"], 10)
        verify_jobs([
            {"name": name, "status": "completed", "conclusion": "success"}
            for name in ["Analyze and test", "Build Android APK"]
        ])

    def test_rejects_success_for_another_commit_or_pull_request_only(self):
        for overrides in [{"head_sha": "b" * 40}, {"event": "pull_request"},
                          {"head_branch": "feature/example"}]:
            with self.subTest(overrides=overrides), self.assertRaises(GateError):
                select_main_run([self.run_data(**overrides)], self.sha)

    def test_does_not_fall_back_to_an_old_success_after_a_failed_new_run(self):
        with self.assertRaises(GateError):
            select_main_run([self.run_data(), self.run_data(id=11, conclusion="failure")], self.sha)

    def test_blocks_pending_cancelled_and_failed_runs(self):
        for status, conclusion in [("in_progress", None), ("completed", "cancelled"),
                                   ("completed", "failure")]:
            with self.subTest(conclusion=conclusion), self.assertRaises(GateError):
                select_main_run([self.run_data(status=status, conclusion=conclusion)], self.sha)

    def test_blocks_missing_or_unsuccessful_quality_job(self):
        for jobs in [[], [{"name": "Build Android APK", "status": "completed", "conclusion": "success"}],
                     [{"name": "Analyze and test", "status": "completed", "conclusion": "skipped"}]]:
            with self.subTest(jobs=jobs), self.assertRaises(GateError):
                verify_jobs(jobs)


if __name__ == "__main__":
    unittest.main()
