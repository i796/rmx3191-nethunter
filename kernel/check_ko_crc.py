#!/usr/bin/env python3
"""Verify ELF __versions CRCs of vendor .ko modules against kernel Module.symvers."""
import glob
import os
import struct
import subprocess
import sys


def load_symvers(path):
    symvers = {}
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            parts = line.strip().split()
            if len(parts) >= 2:
                crc = int(parts[0], 16)
                name = parts[1]
                symvers[name] = crc
    return symvers


def read_ko_versions(ko_path):
    out = subprocess.check_output(["readelf", "-SW", ko_path], text=True)
    off = size = None
    for line in out.splitlines():
        if "__versions" in line:
            parts = line.split("]")[1].split()
            off = int(parts[3], 16)
            size = int(parts[4], 16)
            break
    if off is None:
        return []
    with open(ko_path, "rb") as f:
        f.seek(off)
        data = f.read(size)
    entries = []
    for i in range(0, len(data), 64):
        chunk = data[i : i + 64]
        if len(chunk) < 64:
            break
        crc = struct.unpack("<Q", chunk[:8])[0]
        name = chunk[8:].split(b"\x00", 1)[0].decode("ascii", errors="replace")
        if name:
            entries.append((name, crc))
    return entries


def read_ko_exported_crcs(ko_path):
    """Read __crc_<sym> symbol values exported by a vendor .ko itself (inter-module deps)."""
    out = subprocess.check_output(["readelf", "-sW", ko_path], text=True)
    exported = {}
    for line in out.splitlines():
        parts = line.split()
        if len(parts) >= 8 and parts[7].startswith("__crc_"):
            try:
                val = int(parts[1], 16)
            except ValueError:
                continue
            exported[parts[7][6:]] = val
    return exported


def main():
    if len(sys.argv) != 3:
        print(f"Usage: {sys.argv[0]} <vendor_ko_dir> <Module.symvers>", file=sys.stderr)
        sys.exit(2)

    ko_dir, symvers_path = sys.argv[1], sys.argv[2]
    symvers = load_symvers(symvers_path)
    ko_files = sorted(glob.glob(os.path.join(ko_dir, "*.ko")))
    if not ko_files:
        print(f"No .ko files found in {ko_dir}", file=sys.stderr)
        sys.exit(2)

    # Also gather inter-module CRCs exported by sibling vendor .ko modules
    vendor_exports = {}
    for ko in ko_files:
        vendor_exports.update(read_ko_exported_crcs(ko))

    total_checked = 0
    total_mismatch = 0
    total_missing = 0
    unique_mismatches = {}
    unique_missing = set()

    for ko in ko_files:
        base = os.path.basename(ko)
        vers = read_ko_versions(ko)
        mismatches = []
        missing = []
        from_vendor = 0
        for name, expected_crc in vers:
            total_checked += 1
            if name in symvers:
                actual_crc = symvers[name]
                if actual_crc != expected_crc:
                    mismatches.append((name, expected_crc, actual_crc))
                    unique_mismatches[name] = (expected_crc, actual_crc)
            elif name in vendor_exports:
                actual_crc = vendor_exports[name]
                from_vendor += 1
                if actual_crc != expected_crc:
                    mismatches.append((name, expected_crc, actual_crc))
                    unique_mismatches[name] = (expected_crc, actual_crc)
            else:
                missing.append((name, expected_crc))
                unique_missing.add(name)

        total_mismatch += len(mismatches)
        total_missing += len(missing)
        status = "OK" if not mismatches and not missing else "FAIL"
        print(
            f"[{status:4s}] {base:26s} total={len(vers):3d} "
            f"vendor_dep={from_vendor:2d} mismatch={len(mismatches):3d} missing={len(missing):3d}"
        )
        for name, exp, act in mismatches[:10]:
            print(f"       MISMATCH {name}: vendor=0x{exp:08x} kernel=0x{act:08x}")
        if len(mismatches) > 10:
            print(f"       ... and {len(mismatches) - 10} more mismatches")
        for name, exp in missing[:10]:
            print(f"       MISSING  {name}: vendor=0x{exp:08x}")
        if len(missing) > 10:
            print(f"       ... and {len(missing) - 10} more missing")

    print("-" * 72)
    print(
        f"SUMMARY: modules={len(ko_files)} refs={total_checked} "
        f"mismatches={total_mismatch} (unique={len(unique_mismatches)}) "
        f"missing={total_missing} (unique={len(unique_missing)})"
    )
    if unique_mismatches:
        print("\nUnique mismatched symbols:")
        for name in sorted(unique_mismatches):
            exp, act = unique_mismatches[name]
            print(f"  {name:45s} vendor=0x{exp:08x} kernel=0x{act:08x}")
    if unique_missing:
        print("\nUnique missing symbols:")
        for name in sorted(unique_missing):
            print(f"  {name}")

    sys.exit(0 if total_mismatch == 0 and total_missing == 0 else 1)


if __name__ == "__main__":
    main()
