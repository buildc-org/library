import subprocess
import unittest
from pathlib import Path

HELPERS = Path(__file__).parent / "files/usr/libexec/kernel-devel-helpers.sh"
STUBS = """
set -euo pipefail
source() { :; }
kver() { echo 7.1; }
rpm() { [[ " $PRESENT " == *" $2 "* ]]; }
dnf5() { echo "$*"; }
"""


def run(present, commands):
    helpers = HELPERS.read_text().replace("/usr/lib/kernel-build", "/nonexistent")
    done = subprocess.run(
        ["bash", "-c", STUBS + helpers + commands],
        env={"PATH": "/usr/bin:/bin", "PRESENT": present},
        capture_output=True,
        text=True,
        check=True,
    )
    return [line for line in done.stdout.splitlines() if " remove " in line]


class KernelDevelHelpers(unittest.TestCase):
    def test_a_package_from_an_earlier_layer_stays(self):
        removed = run("gcc make", "kernel_devel_install dkms gcc make; kernel_devel_remove dkms gcc make")
        self.assertEqual(removed, ["-y remove --noautoremove kernel-devel-matched dkms"])

    def test_every_package_that_the_layer_added_goes(self):
        removed = run("", "kernel_devel_install gcc; kernel_devel_remove gcc")
        self.assertEqual(removed, ["-y remove --noautoremove kernel-devel-matched gcc"])

    def test_a_package_that_the_caller_does_not_name_stays(self):
        removed = run("", "kernel_devel_install gcc git; kernel_devel_remove gcc")
        self.assertEqual(removed, ["-y remove --noautoremove kernel-devel-matched gcc"])

    def test_nothing_is_removed_when_the_layer_added_nothing(self):
        present = "kernel-devel-matched gcc"
        self.assertEqual(run(present, "kernel_devel_install gcc; kernel_devel_remove gcc"), [])


if __name__ == "__main__":
    unittest.main()
