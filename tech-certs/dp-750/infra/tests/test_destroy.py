import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().parents[1] / "tf-plan-apply.sh"
STATE_ID = (
    "/subscriptions/test-sub/resourceGroups/test-rg/"
    "providers/Microsoft.Databricks/workspaces/test-workspace"
)


class DestroyWorkspaceTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.directory = Path(self.temp.name)
        self.calls = self.directory / "calls"
        terraform = self.directory / "terraform"
        terraform.write_text(
            """#!/usr/bin/env bash
printf '%s\\n' "$*" >> "$CALLS"
if [[ "$1" == "show" ]]; then
  if [[ "${EMPTY_STATE:-}" == "1" ]]; then
    printf '{"values":{"root_module":{"resources":[]}}}\\n'
  else
    jq -n --arg id "$STATE_ID" \
      '{values:{root_module:{resources:[{address:"azapi_resource.workspace",values:{id:$id}}]}}}'
  fi
fi
"""
        )
        terraform.chmod(0o755)
        self.env = {
            **os.environ,
            "PATH": f"{self.directory}{os.pathsep}{os.environ['PATH']}",
            "CALLS": str(self.calls),
            "STATE_ID": STATE_ID,
            "SB_SUB_ID": "test-sub",
            "DATABRICKS_RG_NAME": "test-rg",
            "MANAGED_WS_NAME": "test-managed-rg",
        }

    def run_script(self, *args):
        return subprocess.run(
            ["bash", str(SCRIPT), *args],
            cwd=self.directory,
            env=self.env,
            capture_output=True,
            text=True,
            check=False,
        )

    def recorded_calls(self):
        return self.calls.read_text() if self.calls.exists() else ""

    def test_matching_workspace_uses_targeted_interactive_destroy(self):
        result = self.run_script("destroy", "test-workspace")

        self.assertEqual(result.returncode, 0, result.stderr)
        calls = self.recorded_calls()
        self.assertIn("destroy -target=azapi_resource.workspace", calls)
        self.assertIn("-var=workspace_name=test-workspace", calls)
        self.assertNotIn("-auto-approve", calls)

    def test_different_workspace_is_rejected(self):
        result = self.run_script("destroy", "other-workspace")

        self.assertNotEqual(result.returncode, 0)
        self.assertIn("does not match", result.stderr)
        self.assertNotIn("destroy ", self.recorded_calls())

    def test_different_subscription_is_rejected(self):
        self.env["SB_SUB_ID"] = "other-sub"
        result = self.run_script("destroy", "test-workspace")

        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("destroy ", self.recorded_calls())

    def test_missing_workspace_in_state_is_rejected(self):
        self.env["EMPTY_STATE"] = "1"
        result = self.run_script("destroy", "test-workspace")

        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Could not read", result.stderr)
        self.assertNotIn("destroy ", self.recorded_calls())

    def test_missing_name_and_unknown_phase_do_not_invoke_terraform(self):
        for args in (("destroy",), ("destory",)):
            with self.subTest(args=args):
                result = self.run_script(*args)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(self.recorded_calls(), "")


if __name__ == "__main__":
    unittest.main()
