#!/usr/bin/env python3
"""
TWRP LXX521 Build Validation Script.

Performs static and CI validation of:
- Device tree consistency (BoardConfig.mk, twrp_lxx521.mk, device.mk)
- Generated image existence and format (vendor_boot.img / recovery.img)
- Boot/vendor_boot header magic & version
- SHA256SUMS generation and verification
- TEE file presence (when enable_tee=true)

Usage:
    python3 .github/scripts/verify_build.py [--image <path>] [--sha256 <path>] [--check-tee]
"""

import sys
import os
import struct
import hashlib
import argparse


VNDRBOOT_MAGIC = b"VNDRBOOT"
ANDROID_BOOT_MAGIC = b"ANDROID!"
MAX_IMAGE_SIZE = 64 * 1024 * 1024  # 64 MB


def check_file_exists(path, desc):
    if not os.path.isfile(path):
        print(f"FAIL: {desc} not found: {path}")
        return False
    print(f"PASS: {desc}: {path} ({os.path.getsize(path):,} bytes)")
    return True


def check_header(image_path):
    """Verify boot/vendor_boot image header magic and version."""
    if not os.path.isfile(image_path):
        print(f"FAIL: Image not found: {image_path}")
        return False

    with open(image_path, "rb") as f:
        header = f.read(8)
        f.seek(0)
        size = os.fstat(f.fileno()).st_size

    if header == VNDRBOOT_MAGIC:
        # vendor_boot header version 4: magic(8) + header_version(2) + ...
        f.seek(0)
        raw = f.read(32)
        hdr_ver = struct.unpack_from("<H", raw, 8)[0] if len(raw) >= 10 else 0
        print(f"PASS: Header magic: VNDRBOOT (vendor_boot header v{hdr_ver})")
        print(f"PASS: Image size: {size:,} bytes ({size / 1024 / 1024:.2f} MB)")
        if size > MAX_IMAGE_SIZE:
            print(f"FAIL: Image exceeds {MAX_IMAGE_SIZE / 1024 / 1024:.0f} MB limit")
            return False
        return True
    elif header[:6] == ANDROID_BOOT_MAGIC[:6]:
        # Legacy boot.img header: magic(8) + kernel_size(4) + ...
        f.seek(0)
        raw = f.read(32)
        hdr_ver = struct.unpack_from("<I", raw, 8)[0] if len(raw) >= 12 else 0
        print(f"PASS: Header magic: ANDROID! (legacy boot header v{hdr_ver})")
        print(f"PASS: Image size: {size:,} bytes ({size / 1024 / 1024:.2f} MB)")
        if size > MAX_IMAGE_SIZE:
            print(f"FAIL: Image exceeds {MAX_IMAGE_SIZE / 1024 / 1024:.0f} MB limit")
            return False
        return True
    else:
        print(f"FAIL: Unknown header magic: {header.hex()}")
        return False


def check_sha256(image_path, sha_path):
    """Verify SHA256SUMS against the image file."""
    if not os.path.isfile(image_path):
        print(f"FAIL: Image not found: {image_path}")
        return False
    if not os.path.isfile(sha_path):
        print(f"FAIL: SHA256SUMS not found: {sha_path}")
        return False

    with open(image_path, "rb") as f:
        actual = hashlib.sha256(f.read()).hexdigest()

    with open(sha_path, "r") as f:
        line = f.readline().strip()
    expected = line.split()[0] if line else ""

    if actual == expected:
        print(f"PASS: SHA256 match: {actual}")
        return True
    else:
        print(f"FAIL: SHA256 mismatch")
        print(f"  Expected: {expected}")
        print(f"  Actual:   {actual}")
        return False


def check_tee_files(tee_dir):
    """Verify TEE binary directories exist when TEE enabled."""
    required_dirs = ["bin", "bin-hw", "lib64", "etc-init", "etc-vintf", "app-t6"]
    all_ok = True
    for d in required_dirs:
        path = os.path.join(tee_dir, d)
        if os.path.isdir(path):
            print(f"PASS: TEE dir present: {d}")
        else:
            print(f"FAIL: TEE dir missing: {d}")
            all_ok = False
    return all_ok


def check_device_tree(dt_path):
    """Basic device tree consistency checks."""
    all_ok = True
    required_files = ["BoardConfig.mk", "device.mk", "twrp_lxx521.mk", "vendorsetup.sh"]
    for f in required_files:
        path = os.path.join(dt_path, f)
        if os.path.isfile(path):
            print(f"PASS: Device tree file present: {f}")
        else:
            print(f"WARN: Device tree file missing: {f}")
            all_ok = False
    return all_ok


def main():
    parser = argparse.ArgumentParser(description="Validate TWRP LXX521 build outputs")
    parser.add_argument("--image", default="/tmp/vendor_boot.img",
                        help="Path to vendor_boot.img")
    parser.add_argument("--sha256", default="/tmp/vendor_boot.sha256",
                        help="Path to SHA256SUMS file")
    parser.add_argument("--check-tee", action="store_true",
                        help="Verify TEE file presence")
    parser.add_argument("--device-tree", default="device/lava/lxx521",
                        help="Path to device tree directory")
    args = parser.parse_args()

    results = []

    print("=" * 60)
    print("TWRP LXX521 Build Validation")
    print("=" * 60)

    # Image checks
    results.append(check_file_exists(args.image, "Generated image"))
    results.append(check_header(args.image))

    # SHA256 check
    results.append(check_sha256(args.image, args.sha256))

    # Device tree static check
    print("\n--- Device Tree Audit ---")
    results.append(check_device_tree(args.device_tree))

    # TEE check
    if args.check_tee:
        print("\n--- TEE File Audit ---")
        results.append(check_tee_files("tee-files"))

    print("\n" + "=" * 60)
    if all(results):
        print("RESULT: ALL CHECKS PASSED")
        return 0
    else:
        print("RESULT: SOME CHECKS FAILED")
        return 1


if __name__ == "__main__":
    sys.exit(main())
