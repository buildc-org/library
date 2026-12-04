#!/usr/bin/env python3
"""Print `<component> <package>...` for every component declaring packages on one base.

The `packages` job dry-runs each line in a container of that base. One line per
component lets the job name the component whose package does not resolve. Run
from the library root.

    packages.py <base>
    packages.py <base> --repos
    packages.py <base> --helpers

`--repos` prints a shell script that sources every repository script this base
would run instead. The job runs it first, because a package from a third-party
archive resolves only after its archive is added. Each repository script runs
with the asset environment its component declares, which is what `buildc`
provides inside a layer. A component that declares no packages is listed too. It
can enable an archive section that other components install from.

`--helpers` prints the `helpers` files that the components on this base
declare. The job copies them to `/ctx/lib` before it runs the repository
script, because a repository script may source one.

A `targets` line and an `on` gate read the names that the base component
provides, as in the `collection` leg on that base.
"""

import re
import shlex
import sys
from pathlib import Path

from closure import base_needs, nodes
from pins import pins

COMPONENTS = Path("components")
QUOTED = re.compile(r'"([^"]*)"')


def gated_out(parents, names):
    """Whether an enclosing `on` gate names nothing in `names`."""
    return any(not set(given) & names for kind, given in parents if kind == "on")


def lists(text, provided):
    """Every package name one manifest installs on one base, in file order.

    Packages outside a gate apply on every base the component targets.
    Packages inside a gate apply only where the base provides a name the gate
    names. A `packages` node writes its names on its line or as the children
    of its block.
    """
    if not targets(text, provided):
        return []
    names = []
    for parents, name, args in nodes(text):
        if gated_out(parents, provided):
            continue
        if name == "packages" and args:
            names += args
        elif parents and parents[-1][0] == "packages":
            names.append(name)
    return names


def targets(text, provided):
    """Whether a `targets` line names one of the `provided` names. A manifest without `targets` builds on every base."""
    lines = re.findall(r'^targets\s(.*)$', text, re.M)
    return not lines or any(set(QUOTED.findall(line)) & provided for line in lines)


def repos(component, text, provided):
    """The repository scripts this component runs on this base, in the order buildc runs them.

    The root `repo.sh` runs first. A `repo-script` node then adds its path where its gates pass.
    """
    found = [component / "repo.sh"] if (component / "repo.sh").is_file() else []
    for parents, name, args in nodes(text):
        if name == "repo-script" and args and not gated_out(parents, provided):
            found.append(component / args[0])
    return found


def helper_files(component, text):
    """Every helper file one component declares, as a path below the library root."""
    return [
        (component / arg).as_posix()
        for parents, name, args in nodes(text)
        if name == "helpers" and not parents
        for arg in args
    ]


def repo_script(text, repo):
    """The shell that sources one repository script with the component's assets exported."""
    lines = [f"    export {name}={shlex.quote(value)}" for name, value in pins(text)]
    lines.append(f"    source {shlex.quote(repo.as_posix())}")
    return "(\n" + "\n".join(lines) + "\n)"


def main(argv):
    if len(argv) not in (2, 3) or (len(argv) == 3 and argv[2] not in ("--repos", "--helpers")):
        sys.exit(__doc__)
    base, mode = argv[1], argv[2] if len(argv) == 3 else None
    provided = set(base_needs(COMPONENTS, base)[0])
    if mode == "--repos":
        print("set -euo pipefail")
    for manifest in sorted(COMPONENTS.rglob("component.kdl")):
        if any(part.startswith(".") for part in manifest.parts[:-1]):
            continue
        text = manifest.read_text()
        if not targets(text, provided):
            continue
        if mode == "--repos":
            for found in repos(manifest.parent, text, provided):
                print(repo_script(text, found))
            continue
        if mode == "--helpers":
            for path in helper_files(manifest.parent, text):
                print(path)
            continue
        names = lists(text, provided)
        if names:
            print(manifest.parent.relative_to(COMPONENTS).as_posix(), *names)


if __name__ == "__main__":
    main(sys.argv)
