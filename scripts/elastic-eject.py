#!/usr/bin/env python3
"""Hybrid distribution CLI for ejecting ElasticUI / ElasticMotionFX / ElasticTextFlow
Swift source files directly into an app target (shadcn/ui-style ownership) while
keeping ElasticMotionCore and ElasticMotionFoundation managed via SwiftPM.

Uses only the Python 3 standard library.
"""

from __future__ import annotations

import argparse
import json
import shutil
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
MANIFEST_PATH = REPO_ROOT / "skills" / "ios-elastic-motion" / "manifest.json"


def load_manifest() -> dict:
    if not MANIFEST_PATH.is_file():
        print(f"Manifest not found: {MANIFEST_PATH}", file=sys.stderr)
        raise SystemExit(1)
    return json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))


def cmd_list(args: argparse.Namespace) -> int:
    data = load_manifest()
    apis = data.get("apis", [])
    module_filter = args.module.lower() if args.module else None
    intent_filter = args.intent.lower() if args.intent else None

    rows: list[dict] = []
    for entry in apis:
        if module_filter and entry.get("module", "").lower() != module_filter:
            continue
        if intent_filter:
            intents = [item.lower() for item in entry.get("intents", [])]
            if not any(intent_filter in item for item in intents):
                continue
        rows.append(entry)

    if not rows:
        print("No matching APIs found.")
        return 0

    print(f"{'Name':<28} {'Module':<24} {'Eject':<6} {'Intents'}")
    print("-" * 88)
    for entry in rows:
        name = entry.get("name", "")
        module = entry.get("module", "")
        ejectable = "yes" if entry.get("ejectable", False) else "spm"
        intents = ", ".join(entry.get("intents", []))
        print(f"{name:<28} {module:<24} {ejectable:<6} {intents}")
    return 0


def cmd_add(args: argparse.Namespace) -> int:
    data = load_manifest()
    apis = data.get("apis", [])
    query = args.name.lower()

    matches = [
        entry
        for entry in apis
        if entry.get("name", "").lower() == query
        or Path(entry.get("file", "")).stem.lower() == query
    ]
    if not matches:
        print(f"Component not found in manifest: {args.name}", file=sys.stderr)
        print("Run 'python3 scripts/elastic-eject.py list' to inspect available components.", file=sys.stderr)
        return 1

    entry = matches[0]
    if not entry.get("ejectable", False) and not args.force:
        print(
            f"'{entry['name']}' belongs to core module '{entry.get('module')}' and is intended "
            "to be consumed via SwiftPM. Pass --force to copy anyway.",
            file=sys.stderr,
        )
        return 1

    src_path = REPO_ROOT / entry["file"]
    if not src_path.is_file():
        print(f"Source file missing: {src_path}", file=sys.stderr)
        return 1

    dest_dir = Path(args.dest).expanduser().resolve()
    dest_file = dest_dir / src_path.name

    if dest_file.exists() and not args.overwrite:
        print(f"Destination already exists: {dest_file} (pass --overwrite to replace)", file=sys.stderr)
        return 1

    if args.dry_run:
        print(f"[dry-run] Would copy {entry['file']} -> {dest_file}")
        return 0

    dest_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src_path, dest_file)
    print(f"Ejected {entry['name']} -> {dest_file}")
    print(f"Source module: {entry.get('module')}")
    print("Required SwiftPM dependency: ElasticMotionFoundation (and ElasticMotionCore)")
    incompatible = entry.get("incompatibleWith", [])
    if incompatible:
        print(f"Avoid combining with: {', '.join(incompatible)}")
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Inspect or eject ElasticMotion components into an app target."
    )
    subparsers = parser.add_subparsers(dest="command", required=True)

    list_parser = subparsers.add_parser("list", help="List available APIs and modules")
    list_parser.add_argument("--module", help="Filter by module name (e.g., ElasticUI)")
    list_parser.add_argument("--intent", help="Filter by UX intent keyword")
    list_parser.set_defaults(func=cmd_list)

    add_parser = subparsers.add_parser("add", help="Copy a component source file into your project")
    add_parser.add_argument("name", help="Component name or Swift filename stem")
    add_parser.add_argument("--dest", required=True, help="Destination directory in your app target")
    add_parser.add_argument("--overwrite", action="store_true", help="Overwrite existing destination file")
    add_parser.add_argument("--force", action="store_true", help="Allow ejecting core SwiftPM files")
    add_parser.add_argument("--dry-run", action="store_true", help="Print action without writing files")
    add_parser.set_defaults(func=cmd_add)

    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
