#!/usr/bin/env python3
# /// script
# requires-python = ">=3.9"
# dependencies = ["jsonschema>=4.18,<5"]
# ///
"""Cross-check the JSON Schemas with an independent implementation (docs/decisions/0008).

1. Checks every schemas/*.schema.json against the draft 2020-12 metaschema.
2. Validates every example listed in schemas/examples/manifest.json against its schema, and
   fails if an example file is missing from the manifest.

Run: uv run scripts/validate-schemas.py
Not part of `swift test`. Schema $ids are identifiers only: references resolve among the local
files, and nothing is fetched over the network.
"""
import json
import re
import sys
from datetime import datetime
from pathlib import Path

from jsonschema import Draft202012Validator, FormatChecker
from referencing import Registry, Resource
from referencing.jsonschema import DRAFT202012

ROOT = Path(__file__).resolve().parent.parent
SCHEMAS = ROOT / "schemas"
EXAMPLES = SCHEMAS / "examples"
MANIFEST = "manifest.json"
BASE = "https://github.com/tmorales2000/receipts/schemas/"

# jsonschema asserts date-time only with an optional extra installed; check it with the stdlib
# instead so the dependency list stays minimal.
RFC3339 = re.compile(
    r"^(\d{4})-(\d{2})-(\d{2})[Tt](\d{2}):(\d{2}):(\d{2})(\.\d+)?([Zz]|[+-]\d{2}:\d{2})$"
)
FORMATS = FormatChecker(formats=())


@FORMATS.checks("date-time")
def is_date_time(value):
    if not isinstance(value, str):
        return True
    m = RFC3339.match(value)
    if not m:
        return False
    year, month, day, hour, minute, second = (int(g) for g in m.groups()[:6])
    try:
        datetime(year, month, day, hour, minute, min(second, 59))
    except ValueError:
        return False
    return second <= 60


def main():
    failures = []

    resources = []
    for path in sorted(SCHEMAS.glob("*.schema.json")):
        schema = json.loads(path.read_text())
        try:
            Draft202012Validator.check_schema(schema)
        except Exception as e:  # SchemaError
            failures.append(f"{path.name}: not a valid 2020-12 schema: {e.message}")
            continue
        if not schema.get("$id", "").startswith(BASE):
            failures.append(f"{path.name}: $id must start with {BASE}")
        resources.append((schema["$id"], Resource.from_contents(schema, default_specification=DRAFT202012)))
        print(f"ok  schema   {path.name}")
    registry = Registry().with_resources(resources)  # no retrieve: unknown refs fail, never fetch

    manifest = json.loads((EXAMPLES / MANIFEST).read_text())["examples"]
    listed = [e["file"] for e in manifest]
    on_disk = sorted(p.name for p in EXAMPLES.glob("*.json") if p.name != MANIFEST)
    for name in sorted(set(on_disk) - set(listed)):
        failures.append(f"examples/{name}: not listed in {MANIFEST}")
    for name in sorted(set(listed) - set(on_disk)):
        failures.append(f"{MANIFEST}: lists missing file {name}")

    for entry in manifest:
        path = EXAMPLES / entry["file"]
        if not path.exists():
            continue
        validator = Draft202012Validator(
            {"$ref": BASE + entry["schema"]}, registry=registry, format_checker=FORMATS
        )
        errors = sorted(validator.iter_errors(json.loads(path.read_text())), key=lambda e: list(e.path))
        for error in errors:
            where = "/".join(str(p) for p in error.absolute_path) or "(root)"
            failures.append(f"examples/{entry['file']} at {where}: {error.message}")
        if not errors:
            print(f"ok  example  {entry['file']} -> {entry['schema']}")

    if failures:
        print()
        for failure in failures:
            print(f"FAIL {failure}")
        print(f"\n{len(failures)} problem(s).")
        return 1
    print("\nAll schemas and examples valid.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
