#!/usr/bin/env python3

"""Report Critical Noble GA linux USNs newer than a reviewed package floor."""

from __future__ import annotations

import argparse
import re
import sys
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from pathlib import Path


OVAL_NAMESPACE = "http://oval.mitre.org/XMLSchema/oval-definitions-5"
NS = {"oval": OVAL_NAMESPACE}
FIXED_VERSION_PATTERN = re.compile(
    r"^'linux' kernel in noble was vulnerable but has been fixed "
    r"\(note: '(6\.8\.0-[0-9]+\.[0-9]+)'\)\.$"
)
GA_VERSION_PATTERN = re.compile(r"^6\.8\.0-([0-9]+)\.([0-9]+)$")
USN_PATTERN = re.compile(r"^USN-[0-9]+-[0-9]+$")


@dataclass(frozen=True, order=True)
class Advisory:
    """One Critical Noble GA linux advisory and its fixed package version."""

    version_key: tuple[int, int]
    usn: str
    fixed_version: str
    issued: str


def parse_ga_version(version: str) -> tuple[int, int]:
    """Return the ABI/upload tuple for an exact Noble GA linux version."""

    match = GA_VERSION_PATTERN.fullmatch(version)
    if match is None:
        raise ValueError(f"not an exact Noble GA linux package version: {version!r}")
    return int(match.group(1)), int(match.group(2))


def parse_advisories(oval_path: Path) -> list[Advisory]:
    """Extract Critical USNs with an exact Noble GA linux fixed-version test."""

    root = ET.parse(oval_path).getroot()
    if root.tag != f"{{{OVAL_NAMESPACE}}}oval_definitions":
        raise ValueError("unexpected Ubuntu OVAL root element or namespace")

    advisories: list[Advisory] = []
    for definition in root.findall("./oval:definitions/oval:definition", NS):
        if definition.get("class") != "patch":
            continue
        metadata = definition.find("oval:metadata", NS)
        if metadata is None:
            raise ValueError("patch definition is missing metadata")
        severity = metadata.findtext("oval:advisory/oval:severity", "", NS)
        if severity != "Critical":
            continue

        fixed_versions = {
            match.group(1)
            for criterion in definition.findall(".//oval:criterion", NS)
            if (match := FIXED_VERSION_PATTERN.fullmatch(
                criterion.get("comment", "")
            ))
        }
        if not fixed_versions:
            continue
        if len(fixed_versions) != 1:
            raise ValueError("one Critical USN has conflicting GA linux versions")

        usn_ids = {
            reference.get("ref_id", "")
            for reference in metadata.findall("oval:reference", NS)
            if reference.get("source") == "USN"
        }
        if len(usn_ids) != 1:
            raise ValueError("one Critical GA linux definition lacks one USN ID")
        usn = usn_ids.pop()
        if USN_PATTERN.fullmatch(usn) is None:
            raise ValueError(f"unexpected Ubuntu security notice ID: {usn!r}")

        issued_element = metadata.find("oval:advisory/oval:issued", NS)
        issued = "" if issued_element is None else issued_element.get("date", "")
        if not issued:
            raise ValueError(f"{usn} lacks an issue date")

        fixed_version = fixed_versions.pop()
        advisories.append(
            Advisory(parse_ga_version(fixed_version), usn, fixed_version, issued)
        )

    if not advisories:
        raise ValueError("no Critical Noble GA linux advisories were found")
    return sorted(set(advisories))


def main() -> int:
    """Parse arguments, report review-triggering drift, and return its status."""

    parser = argparse.ArgumentParser()
    parser.add_argument("oval_path", type=Path)
    parser.add_argument("reviewed_floor")
    args = parser.parse_args()

    try:
        floor_key = parse_ga_version(args.reviewed_floor)
        advisories = parse_advisories(args.oval_path)
    except (ET.ParseError, OSError, ValueError) as error:
        print(
            f"ERROR: unable to interpret Canonical Noble USN OVAL: {error}",
            file=sys.stderr,
        )
        return 2

    newer = [
        advisory for advisory in advisories if advisory.version_key > floor_key
    ]
    if newer:
        print("Critical Ubuntu Noble GA linux advisory drift requires manual review:")
        for advisory in newer:
            print(
                f"  {advisory.usn}\t{advisory.fixed_version}\t{advisory.issued}"
            )
        print(f"Reviewed package floor remains: {args.reviewed_floor}")
        return 1

    latest = advisories[-1]
    print("No Critical Noble GA linux advisory exceeds the reviewed package floor.")
    print(
        f"Latest matching OVAL record: {latest.usn} "
        f"({latest.fixed_version}, {latest.issued})"
    )
    print(f"Reviewed package floor: {args.reviewed_floor}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
