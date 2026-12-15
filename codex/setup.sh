#!/usr/bin/env bash
set -euo pipefail

rules_path="$(dirname -- "${BASH_SOURCE[0]}")/AGENTS.md"
skills_revision=804e66db78fc95bea1d05a142d748f2b4a75489b
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT

git -C "$scratch" init --quiet
git -C "$scratch" fetch --quiet --depth=1 https://github.com/abeyuya/skills.git "$skills_revision"
git -C "$scratch" checkout --quiet --detach FETCH_HEAD

python3 - "$rules_path" "$scratch" "$skills_revision" <<'PY'
import fcntl
import os
import shutil
import sys
from pathlib import Path
from tempfile import TemporaryDirectory

rules_path, source, revision = sys.argv[1:]
rules = Path(rules_path).read_text(encoding="utf-8").rstrip()
plugins = Path(source) / "plugins"
home = Path.home()
codex_home = Path(os.environ.get("CODEX_HOME") or home / ".codex")
agents_home = home / ".agents"
skills_home = agents_home / "skills"
packages = agents_home / "dotfile-pr-skills"
package = packages / f"v1-{revision}"
skill_link = skills_home / "abeyuya-pr"

start = "<!-- abeyuya/dotfile:codex-rules:start -->"
end = "<!-- abeyuya/dotfile:codex-rules:end -->"
block = f"{start}\n{rules}\n{end}"

agents_home.mkdir(parents=True, exist_ok=True)
with (agents_home / ".dotfile-codex-setup.lock").open("a") as lock:
    fcntl.flock(lock, fcntl.LOCK_EX)
    # Codex gives a non-empty global override priority over AGENTS.md.
    instructions = codex_home / "AGENTS.override.md"
    if not instructions.is_file() or not instructions.read_text(encoding="utf-8").strip():
        instructions = codex_home / "AGENTS.md"
    instructions = instructions.resolve()
    original = instructions.read_bytes().decode("utf-8") if instructions.exists() else ""
    before, found_start, managed = original.partition(start)
    _, found_end, after = managed.partition(end)
    if original.count(start) != original.count(end) or original.count(start) > 1 or (
        found_start and not found_end
    ):
        sys.exit(f"Unmatched managed block in {instructions}")
    if found_start:
        updated = before + block + after
    else:
        separator = ""
        if original and not original.endswith("\n\n"):
            separator = "\n" if original.endswith("\n") else "\n\n"
        updated = original + separator + block + "\n"

    if skill_link.is_symlink():
        if skill_link.resolve().parent != packages.resolve():
            sys.exit(f"Existing skill link points outside {packages}: {skill_link}")
    elif skill_link.exists():
        sys.exit(f"Existing skills would be replaced: {skill_link}")

    packages.mkdir(parents=True, exist_ok=True)
    skills_home.mkdir(parents=True, exist_ok=True)
    if not package.is_dir():
        with TemporaryDirectory(prefix=".setup-", dir=packages) as temp:
            staged = Path(temp) / "skills"
            staged.mkdir()
            for plugin in ("pr-create", "pr-review"):
                for skill in sorted((plugins / plugin / "skills").iterdir()):
                    if (skill / "SKILL.md").is_file():
                        shutil.copytree(skill, staged / skill.name)
            guide = "pr-review-style-reference"
            command = plugins / "pr-review" / "commands" / f"{guide}.md"
            guide_body = command.read_text(encoding="utf-8")
            # Codex needs a skill name to discover the upstream Claude command.
            (staged / guide).mkdir()
            (staged / guide / "SKILL.md").write_text(
                guide_body.replace("---\n", f"---\nname: {guide}\n", 1), encoding="utf-8"
            )
            staged.rename(package)

    with TemporaryDirectory(prefix=".setup-", dir=skills_home) as temp:
        staged_link = Path(temp) / skill_link.name
        staged_link.symlink_to(package.resolve(), target_is_directory=True)
        if updated == original:
            os.replace(staged_link, skill_link)
        else:
            instructions.parent.mkdir(parents=True, exist_ok=True)
            with TemporaryDirectory(prefix=".setup-", dir=instructions.parent) as rules_dir:
                staged = Path(rules_dir) / instructions.name
                if instructions.exists():
                    shutil.copy2(instructions, staged)
                staged.write_bytes(updated.encode("utf-8"))
                # Publish the skills first so newly active rules can refer to them.
                os.replace(staged_link, skill_link)
                os.replace(staged, instructions)

print(f"Codex Cloud rules: {instructions}")
print(f"Codex Cloud PR skills: {skill_link} ({revision})")
PY
