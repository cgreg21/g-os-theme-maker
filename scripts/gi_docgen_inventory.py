#!/usr/bin/env python3
"""Build stable JSON manifests from GI-DocGen index.json files."""

from __future__ import annotations

import argparse
import json
import re
from collections import Counter
from pathlib import Path
from typing import Any


def load_index(path: Path) -> dict[str, Any]:
    """Load and validate one GI-DocGen symbols index."""
    data = json.loads(path.read_text(encoding="utf-8"))
    meta = data.get("meta")
    symbols = data.get("symbols")

    if not isinstance(meta, dict):
        raise ValueError(f"{path}: champ 'meta' absent ou invalide")
    if not isinstance(meta.get("ns"), str) or not meta["ns"].strip():
        raise ValueError(f"{path}: meta.ns absent ou invalide")
    if not isinstance(meta.get("version"), str) or not meta["version"].strip():
        raise ValueError(f"{path}: meta.version absent ou invalide")
    if not isinstance(symbols, list):
        raise ValueError(f"{path}: champ 'symbols' absent ou invalide")

    entries = []
    for position, symbol in enumerate(symbols):
        if not isinstance(symbol, dict):
            raise ValueError(f"{path}: symbols[{position}] n'est pas un objet")
        if not isinstance(symbol.get("type"), str) or not symbol["type"]:
            raise ValueError(f"{path}: symbols[{position}].type absent")
        if not isinstance(symbol.get("name"), str) or not symbol["name"]:
            raise ValueError(f"{path}: symbols[{position}].name absent")

        entry = dict(symbol)
        entry["source_page_url"] = None
        entry["page_status"] = "à résoudre"
        entry["translation_status"] = "à traduire"
        entries.append(entry)

    entries.sort(
        key=lambda item: (
            item["type"],
            item.get("type_name", ""),
            item["name"],
            item.get("ident", ""),
        )
    )
    counts = Counter(entry["type"] for entry in entries)

    return {
        "meta": {
            "namespace": meta["ns"],
            "api_version": meta["version"],
            "generator": meta.get("generator"),
            "generator_version": meta.get("generator-version"),
            "source_index": path.name,
        },
        "counts_by_type": dict(sorted(counts.items())),
        "symbol_count": len(entries),
        "symbols": entries,
    }


def output_name(namespace: str, version: str) -> str:
    """Return a filesystem-safe, stable manifest filename."""
    slug = re.sub(r"[^a-z0-9]+", "-", namespace.lower()).strip("-")
    version_slug = re.sub(r"[^a-z0-9]+", "-", version.lower()).strip("-")
    if not slug or not version_slug:
        raise ValueError(f"namespace/version non valides : {namespace!r}/{version!r}")
    return f"{slug}-{version_slug}.json"


def build_manifests(index_paths: list[Path], output_dir: Path) -> list[Path]:
    """Convert all indexes and write one JSON manifest per namespace."""
    if not index_paths:
        raise ValueError("fournir au moins un fichier index.json")

    output_dir.mkdir(parents=True, exist_ok=True)
    written = []
    seen = set()

    for index_path in index_paths:
        manifest = load_index(index_path)
        meta = manifest["meta"]
        name = output_name(meta["namespace"], meta["api_version"])
        if name in seen:
            raise ValueError(f"namespace/version fourni plusieurs fois : {name}")
        seen.add(name)

        destination = output_dir / name
        destination.write_text(
            json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        written.append(destination)

    return written


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Génère un manifeste JSON depuis chaque index GI-DocGen."
    )
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("indexes", nargs="+", type=Path)
    args = parser.parse_args()

    try:
        written = build_manifests(args.indexes, args.output_dir)
    except (OSError, json.JSONDecodeError, ValueError) as error:
        parser.error(str(error))

    for path in written:
        print(path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
