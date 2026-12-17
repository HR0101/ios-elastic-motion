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
    "llms.txt",
    "AGENTS.md",
    "scripts/elastic-eject.py",
    "skills/ios-elastic-motion/manifest.json",
)

REQUIRED_PUBLIC_SYMBOLS = (
    "ElasticMotion",
    "ElasticMotionTheme",
    "ElasticTheme",
    "ElasticSurfaceStyle",
    "ElasticSurface",
    "MotionIntensity",
    "ElasticHapticEngine",
    "ElasticShaders",
    "ElasticMeshBackgroundView",
    "ElasticArchSheetShape",
    "LiquidCancelHeaderView",
    "ElasticSegmentedBar",
    "ElasticPillButtonStyle",
    "ElasticRubberCard",
    "ElasticBurstToggle",
    "ElasticToastPill",
    "ElasticAsyncButton",
    "ElasticRollingNumber",
    "ElasticSwipeActionRow",
    "ElasticDetentSlider",
    "ElasticHeroOverlay",
)

FORBIDDEN_README_PATTERNS = (
    (re.compile(r"\bXcode\s*29\b", re.IGNORECASE), "Xcode 29"),
    (re.compile(r"\biOS\s*29\b", re.IGNORECASE), "iOS 29"),
    (re.compile(r"\biPhone\s*20\b", re.IGNORECASE), "iPhone 20"),
)

UISCREEN_MAIN_PATTERN = re.compile(r"\bUIScreen\s*\.\s*main\b")
ELASTIC_LAYER_HEADER_PATTERN = re.compile(r"@elastic-layer\s*:\s*\S+")
SWIFT_COMMENT_PATTERN = re.compile(r"//[^\n]*|/\*[\s\S]*?\*/")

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
        "AGENTS.md",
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
        repo_root / "Sources/ElasticMotionCore",
        repo_root / "Sources/ElasticMotionFoundation",
        repo_root / "Sources/ElasticUI",
        repo_root / "Sources/ElasticMotionFX",
        repo_root / "Sources/ElasticTextFlow",
        repo_root / "Sources/ElasticMotion",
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


def check_manifest_json(repo_root: Path, errors: list[str]) -> None:
    import json

    manifest_path = repo_root / "skills/ios-elastic-motion/manifest.json"
    if not manifest_path.is_file():
        return
    try:
        data = json.loads(manifest_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        errors.append(f"[manifest] Invalid JSON in manifest.json: {exc}")
        return

    apis = data.get("apis")
    if not isinstance(apis, list) or not apis:
        errors.append("[manifest] manifest.json must contain a non-empty 'apis' list")
        return

    for idx, entry in enumerate(apis):
        rel_file = entry.get("file") if isinstance(entry, dict) else None
        if not rel_file or not isinstance(rel_file, str):
            errors.append(f"[manifest] Entry #{idx} is missing a valid 'file' path")
            continue
        if not (repo_root / rel_file).is_file():
            errors.append(f"[manifest] Entry '{entry.get('name', idx)}' references missing file: {rel_file}")


def _strip_swift_comments(source: str) -> str:
    def _replace(match: re.Match[str]) -> str:
        text = match.group(0)
        return "\n" * text.count("\n")

    return SWIFT_COMMENT_PATTERN.sub(_replace, source)


def check_no_deprecated_uiscreen(repo_root: Path, errors: list[str]) -> None:
    sources_dir = repo_root / "Sources"
    if not sources_dir.is_dir():
        return

    for swift_file in sorted(sources_dir.rglob("*.swift")):
        stripped_text = _strip_swift_comments(swift_file.read_text(encoding="utf-8"))
        rel_path = swift_file.relative_to(repo_root).as_posix()
        for line_no, line in enumerate(stripped_text.splitlines(), start=1):
            if UISCREEN_MAIN_PATTERN.search(line):
                errors.append(
                    f"[deprecated-uiscreen] {rel_path}:{line_no}: UIScreen.main is forbidden for OS 27 multi-window and resizable iPhone compatibility."
                )


def check_metadata_headers(repo_root: Path, errors: list[str]) -> None:
    import json

    manifest_path = repo_root / "skills" / "ios-elastic-motion" / "manifest.json"
    if not manifest_path.is_file():
        return
    try:
        data = json.loads(manifest_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        return

    for entry in data.get("apis", []):
        rel_file = entry.get("file") if isinstance(entry, dict) else None
        if not rel_file or not isinstance(rel_file, str) or not rel_file.endswith(".swift"):
            continue
        target = repo_root / rel_file
        if not target.is_file():
            continue
        header_text = "\n".join(target.read_text(encoding="utf-8").splitlines()[:25])
        if not ELASTIC_LAYER_HEADER_PATTERN.search(header_text):
            errors.append(
                f"[metadata-header] {rel_file}: missing '@elastic-layer:' header required for manifest-registered Swift files."
            )


def main() -> int:
    errors: list[str] = []

    check_required_files(REPO_ROOT, errors)
    check_tracked_filenames(REPO_ROOT, errors)
    check_markdown_links(REPO_ROOT, errors)
    check_forbidden_readme_versions(REPO_ROOT, errors)
    check_public_symbols(REPO_ROOT, errors)
    check_manifest_json(REPO_ROOT, errors)
    check_no_deprecated_uiscreen(REPO_ROOT, errors)
    check_metadata_headers(REPO_ROOT, errors)

    if errors:
        print("Docs drift and hygiene check failed:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print("Docs drift and hygiene check passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
