import tempfile
import unittest
from pathlib import Path

from packages import helper_files, lists, repo_script, repos

MANIFEST = """schema-version 1
packages "htop"
packages enablerepo="secureblue" {
    "trivalent"
    "trivalent-qt6-ui"
}
on "distro/fedora" {
    packages {
        "dnf-plugins-core"
    }
}
on "lineage/debian" { packages "apt-utils"; }
"""

ASSET = """schema-version 1
asset "cuda-keyring" {
    pin {
        version "1.1-1"
        url "https://example/{version}/key.deb"
        sha256 "abc"
    }
}
"""


class Lists(unittest.TestCase):
    def test_a_block_lists_its_names_and_drops_the_batch_property(self):
        self.assertEqual(
            lists(MANIFEST, {"distro/fedora", "lineage/fedora"}),
            ["htop", "trivalent", "trivalent-qt6-ui", "dnf-plugins-core"],
        )

    def test_a_gate_applies_only_where_the_base_provides_a_name_it_names(self):
        self.assertEqual(
            lists(MANIFEST, {"distro/debian", "lineage/debian"}),
            ["htop", "trivalent", "trivalent-qt6-ui", "apt-utils"],
        )


class Helpers(unittest.TestCase):
    def test_a_helper_path_is_resolved_from_the_component_dir(self):
        self.assertEqual(
            helper_files(Path("components/x"), 'helpers "lib/a.sh" "lib/b.sh"\n'),
            ["components/x/lib/a.sh", "components/x/lib/b.sh"],
        )

    def test_a_helper_inside_a_gate_is_not_counted(self):
        self.assertEqual(helper_files(Path("components/x"), 'on "distro/fedora" { helpers "lib/a.sh" }\n'), [])


class Repos(unittest.TestCase):
    def test_the_root_script_runs_before_a_declared_script_whose_gate_passes(self):
        with tempfile.TemporaryDirectory() as temp:
            component = Path(temp)
            (component / "repo.sh").write_text("")
            text = 'on "lineage/debian" { repo-script "deb/repo.sh" }\non "distro/fedora" { repo-script "fedora/repo.sh" }\n'
            self.assertEqual(
                repos(component, text, {"distro/debian", "lineage/debian"}),
                [component / "repo.sh", component / "deb/repo.sh"],
            )


class RepoScript(unittest.TestCase):
    def test_the_script_exports_the_component_assets_before_it_sources_the_repo(self):
        self.assertEqual(
            repo_script(ASSET, Path("components/x/repo.sh")),
            "(\n"
            "    export ASSET_CUDA_KEYRING_VERSION=1.1-1\n"
            "    export ASSET_CUDA_KEYRING_URL=https://example/1.1-1/key.deb\n"
            "    export ASSET_CUDA_KEYRING_SHA256=abc\n"
            "    source components/x/repo.sh\n"
            ")",
        )


if __name__ == "__main__":
    unittest.main()
