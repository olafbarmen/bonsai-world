#!/usr/bin/env python3
"""Verify Mac iCloud Trees.json would not produce the stuck phone counts (97 / 94).

Exit 0 only when the shared catalog looks like the Mac source of truth.
Also writes Database/CatalogSyncStamp.json, WriterLease.json, and TreesCatalog.zip
so iPhone can detect a behind catalog and heal from the ZIP.
"""

from __future__ import annotations

import json
import struct
import sys
import zlib
from datetime import datetime, timezone
from pathlib import Path

TREES = Path.home() / (
    "Library/Mobile Documents/iCloud~no~olafbarmen~BonsaiWorld"
    "/Documents/Bonsai World Library/Database/Trees.json"
)
STAMP = TREES.with_name("CatalogSyncStamp.json")
LEASE = TREES.with_name("WriterLease.json")
ZIP = TREES.with_name("TreesCatalog.zip")

WINTER_STEPS = {"washPot", "cleanTrunk", "limeSulfur", "protectForWinter"}


def _u16(n: int) -> bytes:
    return struct.pack("<H", n)


def _u32(n: int) -> bytes:
    return struct.pack("<I", n)


def make_trees_catalog_zip(trees_json: bytes) -> bytes:
    """Store-method ZIP with a single Trees.json entry (matches LibraryTreesCatalogZip)."""
    name = b"Trees.json"
    crc = zlib.crc32(trees_json) & 0xFFFFFFFF
    size = len(trees_json)
    local = (
        _u32(0x04034B50)
        + _u16(20)
        + _u16(0)
        + _u16(0)
        + _u16(0)
        + _u16(0)
        + _u32(crc)
        + _u32(size)
        + _u32(size)
        + _u16(len(name))
        + _u16(0)
        + name
        + trees_json
    )
    central = (
        _u32(0x02014B50)
        + _u16(20)
        + _u16(20)
        + _u16(0)
        + _u16(0)
        + _u16(0)
        + _u16(0)
        + _u32(crc)
        + _u32(size)
        + _u32(size)
        + _u16(len(name))
        + _u16(0)
        + _u16(0)
        + _u16(0)
        + _u16(0)
        + _u32(0)
        + _u32(0)
        + name
    )
    end = (
        _u32(0x06054B50)
        + _u16(0)
        + _u16(0)
        + _u16(1)
        + _u16(1)
        + _u32(len(central))
        + _u32(len(local))
        + _u16(0)
    )
    return local + central + end


def main() -> int:
    if not TREES.exists():
        print(f"FAIL: missing {TREES}", file=sys.stderr)
        return 1

    trees_bytes = TREES.read_bytes()
    trees = json.loads(trees_bytes)["trees"]

    def in_care(t: dict) -> bool:
        return t.get("disposalMethodID") is None

    my = [t for t in trees if in_care(t) and not t.get("yamadoriNursery")]
    summer = [
        t
        for t in my
        if t.get("placementStrategy") == "seasonal" and t.get("seasonPlacement") == "summer"
    ]
    winter_checklist = [
        t
        for t in summer
        if not WINTER_STEPS.issubset(set(t.get("winterCareCompletedSteps") or []))
    ]

    stamp = {
        "treeCount": len(trees),
        "myTreesCount": len(my),
        "seasonalSummerCount": len(summer),
        "deviceName": "Olaf’s MacBook Pro",
        "writtenAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    }
    STAMP.write_text(json.dumps(stamp, indent=2, sort_keys=True) + "\n")
    # Phone already downloads WriterLease — put counts there so behind-detection works without CatalogSyncStamp.
    # Match Foundation JSONEncoder Date = seconds since 2001-01-01 (not ISO-8601).
    apple_ref = datetime(2001, 1, 1, tzinfo=timezone.utc)
    now = datetime.now(timezone.utc)
    lease = {
        "deviceName": stamp["deviceName"],
        "updatedAt": (now - apple_ref).total_seconds(),
        "treeCount": stamp["treeCount"],
        "myTreesCount": stamp["myTreesCount"],
    }
    LEASE.write_text(json.dumps(lease, indent=2, sort_keys=True) + "\n")
    ZIP.write_bytes(make_trees_catalog_zip(trees_bytes))

    print(f"Trees.json: {TREES}")
    print(f"  total={stamp['treeCount']} myTrees={stamp['myTreesCount']} summer={stamp['seasonalSummerCount']}")
    print(f"  winterChecklist(active)={len(winter_checklist)}")
    print(f"Wrote {STAMP}")
    print(f"Wrote {LEASE} with catalog counts")
    print(f"Wrote {ZIP} ({ZIP.stat().st_size} bytes)")

    failures: list[str] = []
    if stamp["treeCount"] < 120:
        failures.append(f"treeCount {stamp['treeCount']} < 120 (phone stuck at ~97)")
    if stamp["myTreesCount"] < 100:
        failures.append(f"myTreesCount {stamp['myTreesCount']} < 100")
    if len(winter_checklist) >= 20:
        failures.append(
            f"winterChecklist {len(winter_checklist)} >= 20 (phone stuck at ~94 summer trees)"
        )
    if stamp["treeCount"] <= 97:
        failures.append("catalog is not ahead of phone's 97")

    if failures:
        print("FAIL:", file=sys.stderr)
        for line in failures:
            print(f"  - {line}", file=sys.stderr)
        return 1

    print("OK: Mac catalog is ahead of the stuck phone snapshot; stamp + ZIP written.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
