#!/usr/bin/env python3
"""Inject the location/foreground-service permissions the app needs into the
AndroidManifest that `flutter create` generates.

Idempotent: only adds permissions that are not already present. Run after
`flutter create --platforms=android .`.
"""
import pathlib
import sys

MANIFEST = pathlib.Path("android/app/src/main/AndroidManifest.xml")

PERMISSIONS = [
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.ACCESS_BACKGROUND_LOCATION",
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_LOCATION",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.WAKE_LOCK",
]


def main() -> int:
    if not MANIFEST.exists():
        print(f"ERROR: {MANIFEST} not found. Run `flutter create --platforms=android .` first.")
        return 1

    text = MANIFEST.read_text(encoding="utf-8")

    to_add = [p for p in PERMISSIONS if p not in text]
    if not to_add:
        print("All permissions already present - nothing to do.")
        return 0

    block = "\n".join(
        f'    <uses-permission android:name="{p}" />' for p in to_add
    )

    if "<application" not in text:
        print("ERROR: no <application> tag found in manifest.")
        return 1

    text = text.replace("<application", block + "\n\n    <application", 1)
    MANIFEST.write_text(text, encoding="utf-8")
    print(f"Added {len(to_add)} permission(s): {', '.join(p.split('.')[-1] for p in to_add)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
