#!/usr/bin/env python3
"""Validate all Agent Skill directories in this repository."""

from __future__ import annotations

from datetime import datetime
from pathlib import Path
import re
import sys


NAME_RE = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
IGNORED_DIRECTORIES = {".git", "scripts"}


def extract_frontmatter(text: str) -> str:
    if not text.startswith("---\n"):
        raise ValueError("SKILL.md does not start with YAML frontmatter")
    end = text.find("\n---", 4)
    if end == -1:
        raise ValueError("SKILL.md has no closing frontmatter marker")
    return text[4:end]


def validate(directory: Path) -> None:
    skill_file = directory / "SKILL.md"
    text = skill_file.read_text(encoding="utf-8")
    frontmatter = extract_frontmatter(text)

    name_match = re.search(r"^name:\s*(.+)\s*$", frontmatter, re.MULTILINE)
    description_match = re.search(
        r"^description:\s*(.+)\s*$", frontmatter, re.MULTILINE
    )
    if not name_match or not description_match:
        raise ValueError("frontmatter requires name and description")

    name = name_match.group(1).strip().strip("\"'")
    description = description_match.group(1).strip().strip("\"'")
    if not 1 <= len(name) <= 64 or not NAME_RE.fullmatch(name):
        raise ValueError("name is not valid kebab-case")
    if name != directory.name:
        raise ValueError(f"name {name!r} does not match directory {directory.name!r}")
    if not description or len(description) > 1024 or "<" in description or ">" in description:
        raise ValueError("description is invalid")
    if len(text.splitlines()) >= 500:
        raise ValueError("SKILL.md exceeds 500 lines")

    version = re.search(
        r"^metadata:\n(?:[ \t]+.*\n)*?[ \t]+version:\s*(.+)$",
        frontmatter,
        re.MULTILINE,
    )
    release_date = re.search(
        r"^metadata:\n(?:[ \t]+.*\n)*?[ \t]+release_date:\s*(.+)$",
        frontmatter,
        re.MULTILINE,
    )
    if version and not version.group(1).strip().strip("\"'"):
        raise ValueError("metadata.version is empty")
    if release_date:
        value = release_date.group(1).strip().strip("\"'")
        datetime.strptime(value, "%Y-%m-%d")

    if (directory / "README.md").exists():
        raise ValueError("skill folders must not contain README.md")


def main() -> int:
    root = Path(__file__).resolve().parents[1]
    skills = sorted(
        path
        for path in root.iterdir()
        if path.is_dir()
        and path.name not in IGNORED_DIRECTORIES
        and (path / "SKILL.md").exists()
    )
    if not skills:
        print("No skills found", file=sys.stderr)
        return 1

    failures = 0
    for skill in skills:
        try:
            validate(skill)
            print(f"OK {skill.name}")
        except Exception as exc:
            print(f"ERROR {skill.name}: {exc}", file=sys.stderr)
            failures += 1
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
