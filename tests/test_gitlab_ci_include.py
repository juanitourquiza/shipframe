import importlib.util
import tempfile
import unittest
from pathlib import Path


SCRIPT = Path(__file__).parents[1] / "scripts/manage-gitlab-ci-include.py"
spec = importlib.util.spec_from_file_location("manage_gitlab_ci_include", SCRIPT)
manager = importlib.util.module_from_spec(spec)
assert spec.loader
spec.loader.exec_module(manager)


def install(source: str) -> str:
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / ".gitlab-ci.yml"
        path.write_text(source, encoding="utf-8")
        return manager.updated_content(path)


class StagesTests(unittest.TestCase):
    """The review job runs in `test`; GitLab rejects jobs in undeclared stages (#49)."""

    def test_refuses_block_stages_without_test(self):
        with self.assertRaisesRegex(ValueError, "stages.*test"):
            install("stages:\n  - build\n  - deploy\n")

    def test_refuses_flow_stages_without_test(self):
        with self.assertRaisesRegex(ValueError, "stages.*test"):
            install("stages: [build, deploy]  # custom\n")

    def test_accepts_stages_that_include_test(self):
        for source in (
            "stages:\n  - build\n  - test   # unit\n  - deploy\n",
            "stages: [build, 'test', deploy]\n",
            "stages:\n  - \"test\"\n",
        ):
            with self.subTest(source=source):
                self.assertIn("shipframe-ai-mr-review:", install(source))

    def test_accepts_default_stages(self):
        self.assertIn("shipframe-ai-mr-review:", install("build:\n  script: make\n"))
        self.assertIn("shipframe-ai-mr-review:", install(""))

    def test_ignores_nested_stages_keys(self):
        source = "build:\n  stage: build\n  stages: [build]\n"
        self.assertIn("shipframe-ai-mr-review:", install(source))

    def test_leaves_unsupported_stage_forms_alone(self):
        # Anchors, aliases and multiline flow lists cannot be read safely here.
        for source in ("stages: *default_stages\n", "stages: [build,\n  deploy]\n"):
            with self.subTest(source=source):
                self.assertIn("shipframe-ai-mr-review:", install(source))


if __name__ == "__main__":
    unittest.main()
