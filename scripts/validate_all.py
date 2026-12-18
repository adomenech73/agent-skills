#!/usr/bin/env python3
"""Validate all Agent Skill directories in this repository."""

from __future__ import annotations

from datetime import datetime
import json
from pathlib import Path
import re
import subprocess
import sys


NAME_RE = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
IGNORED_DIRECTORIES = {".git", "scripts"}
EXECUTION_POLICY_HEADING = "## Agent Execution Policy"
FORBIDDEN_PATTERNS = {
    "mutable latest installation": re.compile(r"@latest\b"),
    "broad Azure administrator grant": re.compile(
        r"\bGRANT\s+azure_pg_admin\s+TO\b", re.IGNORECASE
    ),
    "inline SQL password": re.compile(r"\bPASSWORD\s+['\"][^'\"]+['\"]", re.IGNORECASE),
    "credential-bearing PostgreSQL URL": re.compile(
        r"postgres(?:ql)?://[^:\s/]+:[^@\s]+@", re.IGNORECASE
    ),
    "secret value passed as a process argument": re.compile(
        r"--from-literal=[A-Z0-9_]*(KEY|SECRET|TOKEN|PASSWORD|CREDENTIAL)",
        re.IGNORECASE,
    ),
    "mutable source link": re.compile(
        r"github\.com/[^)\s]+/(?:blob|tree)/(?:main|master)\b", re.IGNORECASE
    ),
}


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
    if EXECUTION_POLICY_HEADING not in text:
        raise ValueError("SKILL.md is missing the Agent Execution Policy")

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
    if (directory / "plan.md").exists():
        raise ValueError("skill folders must not retain ingestion plan.md files")

    for path in sorted(p for p in directory.rglob("*") if p.is_file()):
        content = path.read_text(encoding="utf-8")
        for label, pattern in FORBIDDEN_PATTERNS.items():
            if pattern.search(content):
                raise ValueError(f"{path.relative_to(directory)} contains {label}")

        if path.suffix == ".json":
            json.loads(content)
        elif path.suffix == ".sh":
            result = subprocess.run(
                ["bash", "-n", str(path)],
                capture_output=True,
                text=True,
                check=False,
            )
            if result.returncode:
                raise ValueError(
                    f"{path.relative_to(directory)} fails bash syntax validation: "
                    f"{result.stderr.strip()}"
                )
        elif path.suffix == ".md":
            if path.name == "troubleshooting.md" and "untrusted data" not in content:
                raise ValueError(
                    f"{path.relative_to(directory)} must define an untrusted-data "
                    "boundary for diagnostic artifacts"
                )
            for target in re.findall(r"\]\(([^)]+)\)", content):
                if (
                    "://" in target
                    or target.startswith("#")
                    or target.startswith("mailto:")
                ):
                    continue
                local_target = target.split("#", 1)[0]
                if local_target and not (path.parent / local_target).resolve().exists():
                    raise ValueError(
                        f"{path.relative_to(directory)} has broken local link {target}"
                    )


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
