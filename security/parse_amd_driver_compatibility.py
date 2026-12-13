#!/usr/bin/env python3

"""Validate one exact AMDGPU-to-ROCm compatibility-table relationship."""

from html.parser import HTMLParser
from pathlib import Path
import sys


class CompatibilityTableParser(HTMLParser):
    """Collect normalized HTML table cells without depending on page styling."""

    def __init__(self) -> None:
        super().__init__()
        self._in_cell = False
        self._cell_parts: list[str] = []
        self._row: list[str] = []
        self.rows: list[list[str]] = []

    def handle_starttag(
        self, tag: str, attrs: list[tuple[str, str | None]]
    ) -> None:
        del attrs
        if tag in {"td", "th"}:
            self._in_cell = True
            self._cell_parts = []

    def handle_endtag(self, tag: str) -> None:
        if tag in {"td", "th"} and self._in_cell:
            self._row.append(" ".join(" ".join(self._cell_parts).split()))
            self._in_cell = False
        elif tag == "tr" and self._row:
            self.rows.append(self._row)
            self._row = []

    def handle_data(self, data: str) -> None:
        if self._in_cell:
            self._cell_parts.append(data)


def main() -> int:
    if len(sys.argv) != 4:
        print(
            "Usage: parse_amd_driver_compatibility.py "
            "<html-file> <driver-family> <rocm-family>",
            file=sys.stderr,
        )
        return 2

    html_path = Path(sys.argv[1])
    driver_family = sys.argv[2]
    rocm_family = sys.argv[3]
    try:
        html_text = html_path.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as error:
        print(f"ERROR: unable to read AMD compatibility document: {error}", file=sys.stderr)
        return 2

    parser = CompatibilityTableParser()
    try:
        parser.feed(html_text)
        parser.close()
    except Exception as error:  # HTMLParser exposes malformed-input failures.
        print(f"ERROR: unable to parse AMD compatibility document: {error}", file=sys.stderr)
        return 2

    matching_rows = [
        row for row in parser.rows if row and row[0] == driver_family
    ]
    if len(matching_rows) != 1 or len(matching_rows[0]) != 2:
        print(
            f"ERROR: expected exactly one two-cell row for AMDGPU {driver_family}!",
            file=sys.stderr,
        )
        return 1

    supported_families = {
        item.strip() for item in matching_rows[0][1].split(",") if item.strip()
    }
    if rocm_family not in supported_families:
        print(
            f"ERROR: AMDGPU {driver_family} no longer lists ROCm {rocm_family}!",
            file=sys.stderr,
        )
        return 1

    print(
        f"AMD compatibility row still lists AMDGPU {driver_family} with ROCm {rocm_family}."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
