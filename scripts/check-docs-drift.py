#!/usr/bin/env python3
"""Repository documentation drift and hygiene checker.

Uses only the Python 3 standard library.
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import unquote

REPO_ROOT = Path(__file__).resolve().parent.parent

REQUIRED_ROOT_FILES = (
    "LICENSE",
    "Package.swift",
)

REQUIRED_PUBLIC_SYMBOLS = (
    "ElasticMotion",
    "ElasticMotionTheme",
    "ElasticArchSheetShape",
    "LiquidCancelHeaderView",
    "ElasticSegmentedBar",
    "ElasticPillButtonStyle",
    "ElasticRubberCard",
    "ElasticBurstToggle",
    "ElasticToastPill",
)

FORBIDDEN_README_PATTERNS = (
    (re.compile(r"\bXcode\s*27\b", re.IGNORECASE), "Xcode 27"),
    (re.compile(r"\biOS\s*27\b", re.IGNORECASE), "iOS 27"),
    (re.compile(r"\biPhone\s*18\b", re.IGNORECASE), "iPhone 18"),
)

MARKDOWN_LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
FENCED_CODE_BLOCK_RE = re.compile(r"```[\s\S]*?```", re.MULTILINE)
EXTERNAL_LINK_PREFIXES = ("http://", "https://", "mailto:", "tel:", "data:")


def get_tracked_files(repo_root: Path) -> list[str]:
    try:
        proc = subprocess.run(
            ["git", "ls-files", "-z"],
            cwd=repo_root,
            check=True,
            capture_output=True,
        )
        raw = proc.stdout.decode("utf-8", errors="surrogateescape")
        return [entry for entry in raw.split("\0") if entry]
    except (OSError, subprocess.CalledProcessError):
        skip_dirs = {".git", ".build", ".swiftpm", ".derivedData", "DerivedData"}
        results: list[str] = []
        for path in repo_root.rglob("*"):
            if path.is_file() and not any(part in skip_dirs for part in path.parts):
                results.append(path.relative_to(repo_root).as_posix())
        return sorted(results)


def check_required_files(repo_root: Path, errors: list[str]) -> None:
    for rel_path in REQUIRED_ROOT_FILES:
        if not (repo_root / rel_path).is_file():
            errors.append(f"[required-file] Missing required file: {rel_path}")


def check_tracked_filenames(repo_root: Path, errors: list[str]) -> None:
    for rel_path in get_tracked_files(repo_root):
        has_non_ascii = any(ord(ch) > 127 for ch in rel_path)
        has_space = " " in rel_path
        if has_non_ascii or has_space:
            reasons: list[str] = []
            if has_non_ascii:
                reasons.append("non-ASCII characters")
            if has_space:
                reasons.append("spaces")
            reason_text = " and ".join(reasons)
            errors.append(
                f"[filename] Tracked path contains {reason_text}: {rel_path}"
            )


def collect_markdown_targets(repo_root: Path, errors: list[str]) -> list[Path]:
    targets: list[Path] = []
    required_docs = (
        "README.md",
        "skills/ios-elastic-motion/SKILL.md",
    )
    optional_docs = (
        "README.ja.md",
    )

    for rel_path in required_docs:
        doc_path = repo_root / rel_path
        if doc_path.is_file():
            targets.append(doc_path)
        else:
            errors.append(f"[docs] Missing expected documentation file: {rel_path}")

    for rel_path in optional_docs:
        doc_path = repo_root / rel_path
        if doc_path.is_file():
            targets.append(doc_path)

    references_dir = repo_root / "skills/ios-elastic-motion/references"
    if references_dir.is_dir():
        targets.extend(sorted(references_dir.glob("*.md")))

    return targets


def normalize_link_target(raw_target: str) -> str:
    target = raw_target.strip()
    if target.startswith("<") and ">" in target:
        target = target[1 : target.index(">")].strip()
    else:
        parts = target.split()
        target = parts[0] if parts else ""
    return target


def check_markdown_links(repo_root: Path, errors: list[str]) -> None:
    for md_path in collect_markdown_targets(repo_root, errors):
        rel_md = md_path.relative_to(repo_root).as_posix()
        content = md_path.read_text(encoding="utf-8")
        stripped = FENCED_CODE_BLOCK_RE.sub("", content)

        for match in MARKDOWN_LINK_RE.finditer(stripped):
            target = normalize_link_target(match.group(1))
            if not target or target.startswith("#"):
                continue
            if target.lower().startswith(EXTERNAL_LINK_PREFIXES):
                continue

            path_part = target.split("#", 1)[0].split("?", 1)[0]
            if not path_part:
                continue

            decoded = unquote(path_part)
            if decoded.startswith("/"):
                resolved = (repo_root / decoded.lstrip("/")).resolve()
            else:
                resolved = (md_path.parent / decoded).resolve()

            if not resolved.exists():
                errors.append(
                    f"[broken-link] {rel_md} -> '{target}' does not exist"
                )


def check_forbidden_readme_versions(repo_root: Path, errors: list[str]) -> None:
    for rel_path in ("README.md", "README.ja.md"):
        doc_path = repo_root / rel_path
        if not doc_path.is_file():
            continue
        lines = doc_path.read_text(encoding="utf-8").splitlines()
        for line_no, line in enumerate(lines, start=1):
            for pattern, label in FORBIDDEN_README_PATTERNS:
                if pattern.search(line):
                    errors.append(
                        f"[fictional-version] {rel_path}:{line_no} contains '{label}'"
                    )


def check_public_symbols(repo_root: Path, errors: list[str]) -> None:
    source_dirs = (
        repo_root / "Sources/ElasticMotion",
        repo_root / "Sources/ElasticMotionCore",
    )
    swift_files: list[Path] = []
    for src_dir in source_dirs:
        if src_dir.is_dir():
            swift_files.extend(sorted(src_dir.rglob("*.swift")))

    if not swift_files:
        errors.append(
            "[public-symbols] No Swift files found under Sources/ElasticMotion or Sources/ElasticMotionCore"
        )
        return

    code_lines: list[str] = []
    for swift_file in swift_files:
        for line in swift_file.read_text(encoding="utf-8").splitlines():
            stripped = line.lstrip()
            if stripped.startswith("//"):
                continue
            code_lines.append(line)

    combined = "\n".join(code_lines)
    for symbol in REQUIRED_PUBLIC_SYMBOLS:
        pattern = re.compile(
            rf"\bpublic\b[^\n{{]*\b(?:enum|struct|class|actor|protocol|typealias)\s+{re.escape(symbol)}\b"
        )
        if not pattern.search(combined):
            errors.append(
                f"[public-symbols] Missing public declaration for '{symbol}' in Sources/ElasticMotion* "
            )


def main() -> int:
    errors: list[str] = []

    check_required_files(REPO_ROOT, errors)
    check_tracked_filenames(REPO_ROOT, errors)
    check_markdown_links(REPO_ROOT, errors)
    check_forbidden_readme_versions(REPO_ROOT, errors)
    check_public_symbols(REPO_ROOT, errors)

    if errors:
        print("Docs drift and hygiene check failed:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print("Docs drift and hygiene check passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
