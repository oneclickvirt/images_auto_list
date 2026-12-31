import contextlib
import gzip
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "actions/publish-archives"))
import publish


class PublicationTests(unittest.TestCase):
    def setUp(self):
        scope = contextlib.ExitStack()
        self.addCleanup(scope.close)
        scope.enter_context(contextlib.chdir(scope.enter_context(tempfile.TemporaryDirectory())))
        self.files = ["spiritlhl_ubuntu_amd64.tar.gz", "spiritlhl_ubuntu_arm64.tar.gz"]
        self.assets = {}
        self.digests = {}
        self.operations = []
        self.fail = None
        self.next_id = 1
        for name in self.files:
            self.add(name, b"original")
            data = gzip.compress(name.encode())
            Path(name).write_bytes(data)
            self.digests[name] = self.digest(data)
        self.original = self.snapshot()
        scope.enter_context(patch.object(publish.time, "sleep"))
        scope.enter_context(patch.object(publish, "api", self.api))
        scope.enter_context(patch.object(publish, "gh", self.upload))

    @staticmethod
    def digest(data):
        return "sha256:" + hashlib.sha256(data).hexdigest()

    def add(self, name, data):
        self.assertNotIn(name, self.snapshot())
        self.assets[self.next_id] = {"id": self.next_id, "name": name, "size": len(data),
                                     "state": "uploaded", "digest": self.digest(data)}
        self.next_id += 1

    def snapshot(self):
        return {row["name"]: row["digest"] for row in self.assets.values()}

    def upload(self, *args, **kwargs):
        self.assertEqual(args[:3], ("release", "upload", "ubuntu"))
        self.assertEqual(len(args), 4)
        path = Path(args[3])
        self.assertIn(".ci-stage-", path.name)
        self.operations.append("upload")
        bad = self.fail == "bad-digest" and "arm64" in path.name
        self.add(path.name, b"corrupt" if bad else path.read_bytes())
        if self.fail == "lost-ack":
            raise subprocess.TimeoutExpired("upload", 600)

    def api(self, path, *args):
        if path == "tags/ubuntu":
            return {"id": 123}
        if path == "123/assets?per_page=100":
            return [dict(row) for row in self.assets.values()]
        asset = self.assets[int(path.split("/")[-1])]
        if not args:
            return dict(asset)
        self.operations.append(args[1])
        if args[1] == "DELETE":
            self.assertIn(".ci-", asset["name"])
            del self.assets[asset["id"]]
        else:
            self.assertEqual(args[:3], ("--method", "PATCH", "-f"))
            dest = args[3].removeprefix("name=")
            self.assertNotIn(dest, self.snapshot())
            if self.fail == "promotion" and dest == self.files[1] and ".ci-stage-" in asset["name"]:
                raise subprocess.CalledProcessError(1, "rename")
            asset["name"] = dest
        if self.fail == "lost-ack":
            raise subprocess.TimeoutExpired("mutation", 90)
        return dict(asset)

    def test_both_staged_before_first_rename_and_repeat_is_noop(self):
        publish.publish("ubuntu")
        self.assertEqual(self.snapshot(), self.digests)
        self.assertEqual(self.operations[:3], ["upload", "upload", "PATCH"])
        self.operations.clear()
        publish.publish("ubuntu")
        self.assertFalse(self.operations)

    def test_missing_architecture_is_recreated(self):
        del self.assets[2]
        publish.publish("ubuntu")
        self.assertEqual(self.snapshot(), self.digests)

    def test_corrupt_upload_does_not_move_public_names(self):
        self.fail = "bad-digest"
        with self.assertRaisesRegex(RuntimeError, "stage"):
            publish.publish("ubuntu")
        self.assertEqual(self.snapshot(), self.original)
        self.assertNotIn("PATCH", self.operations)

    def test_second_promotion_failure_restores_both_originals(self):
        self.fail = "promotion"
        with self.assertRaisesRegex(RuntimeError, "rename"):
            publish.publish("ubuntu")
        self.assertEqual(self.snapshot(), self.original)
        self.assertEqual(set(self.assets), {1, 2})

    def test_timeout_after_commit_reconciles_without_duplicate_writes(self):
        self.fail = "lost-ack"
        publish.publish("ubuntu")
        self.assertEqual(self.snapshot(), self.digests)
        self.assertEqual(self.operations, ["upload"] * 2 + ["PATCH"] * 4 + ["DELETE"] * 2)

    def test_missing_local_archive_never_changes_remote(self):
        Path(self.files[1]).unlink()
        with self.assertRaises(ValueError):
            publish.publish("ubuntu")
        self.assertFalse(self.operations)
