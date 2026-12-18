#!/usr/bin/env python3
"""Adds INTERNET + ACCESS_NETWORK_STATE permissions and the app label to the
generated android/app/src/main/AndroidManifest.xml.
Without INTERNET in the MAIN manifest the RELEASE apk cannot reach Firebase."""
import re, sys, pathlib

p = pathlib.Path("android/app/src/main/AndroidManifest.xml")
if not p.exists():
    sys.exit("Run this from the project root after `flutter create .`")
s = p.read_text(encoding="utf-8")
perms = ['<uses-permission android:name="android.permission.INTERNET"/>',
         '<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>']
for perm in perms:
    name = re.search(r'android:name="([^"]+)"', perm).group(1)
    if name not in s:
        s = s.replace("<application", perm + "\n    <application", 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="TripNest"', s, count=1)
p.write_text(s, encoding="utf-8")
print("AndroidManifest.xml patched")
