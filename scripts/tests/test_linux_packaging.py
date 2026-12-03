import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
import unittest
import zipfile

ROOT = Path(__file__).resolve().parents[2]
PACKAGING = ROOT / "packaging" / "linux"


class LinuxPackagingTest(unittest.TestCase):
    def test_shell_scripts_parse(self):
        for script in PACKAGING.rglob("*.sh"):
            subprocess.run(["bash", "-n", str(script)], check=True)

    def test_manifest_checksums_and_architectures(self):
        for arm in (False, True):
            with self.subTest(arm=arm), tempfile.TemporaryDirectory() as directory:
                out = Path(directory)
                for name in ["flex-linux.zip"] + (["flex-linux-arm64.zip"] if arm else []):
                    with zipfile.ZipFile(out / name, "w") as archive:
                        archive.writestr("flex", "fixture")
                subprocess.run(["bash", str(PACKAGING / "metadata.sh"), str(out), "1.2.3"],
                               env={**os.environ, "PACKAGE_RELEASE_DATE": "2026-12-03"}, check=True)
                manifest = (out / "io.github.brandonp2412.Flex.yml").read_text()
                pkgbuild = (out / "PKGBUILD").read_text()
                digest = hashlib.sha256((out / "flex-linux.zip").read_bytes()).hexdigest()
                self.assertIn(digest, manifest)
                self.assertIn(digest, pkgbuild)
                self.assertEqual("flex-linux-arm64.zip" in manifest, arm)
                self.assertEqual("source_aarch64" in pkgbuild, arm)
                self.assertNotIn("UNAVAILABLE", manifest)
                self.assertNotIn("@VERSION@", pkgbuild)
                subprocess.run(["sha256sum", "-c", "SHA256SUMS"], cwd=out, check=True)


if __name__ == "__main__":
    unittest.main()
