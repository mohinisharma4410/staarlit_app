"""Applies Starlit's Android settings to the generated android/ project.

Run after `flutter create --platforms=android .` (Codemagic does this).
Safe to run more than once. Works with both Gradle flavours Flutter
generates (build.gradle.kts and build.gradle):

  * app name "Starlit" and the INTERNET permission
  * minSdk 23 (Firebase) and NDK 27 (what the Firebase plugins ask for)
  * release signing from Codemagic's keystore when one is attached
    (CM_KEYSTORE_PATH, CM_KEYSTORE_PASSWORD, CM_KEY_ALIAS, CM_KEY_PASSWORD);
    otherwise the debug key, so a quick test build still works
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

NDK = "27.0.12077973"
MIN_SDK = 23


def patch_manifest(text: str) -> str:
    text = re.sub(r'android:label="[^"]*"', 'android:label="Starlit"', text, count=1)
    if "android.permission.INTERNET" not in text:
        text = re.sub(r"(<manifest[^>]*>)", r'\1\n    <uses-permission android:name="android.permission.INTERNET"/>', text, count=1)
    return text


KTS_SIGNING = '''    signingConfigs {
        create("release") {
            val keystore = System.getenv("CM_KEYSTORE_PATH")
            if (keystore != null) {
                storeFile = file(keystore)
                storePassword = System.getenv("CM_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("CM_KEY_ALIAS")
                keyPassword = System.getenv("CM_KEY_PASSWORD")
            }
        }
    }

'''

GROOVY_SIGNING = '''    signingConfigs {
        release {
            if (System.getenv("CM_KEYSTORE_PATH")) {
                storeFile file(System.getenv("CM_KEYSTORE_PATH"))
                storePassword System.getenv("CM_KEYSTORE_PASSWORD")
                keyAlias System.getenv("CM_KEY_ALIAS")
                keyPassword System.getenv("CM_KEY_PASSWORD")
            }
        }
    }

'''


def patch_gradle(text: str, kotlin: bool) -> str:
    # NDK and minimum Android version.
    text = re.sub(r"ndkVersion\s*=\s*flutter\.ndkVersion", f'ndkVersion = "{NDK}"', text)
    text = re.sub(r"ndkVersion\s+flutter\.ndkVersion", f'ndkVersion "{NDK}"', text)
    text = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", f"minSdk = {MIN_SDK}", text)
    text = re.sub(r"minSdkVersion\s*=?\s*flutter\.minSdkVersion", f"minSdkVersion {MIN_SDK}", text)

    # Release signing (only once).
    if "CM_KEYSTORE_PATH" not in text:
        text = text.replace("    buildTypes {", (KTS_SIGNING if kotlin else GROOVY_SIGNING) + "    buildTypes {", 1)
        if kotlin:
            text = text.replace(
                'signingConfig = signingConfigs.getByName("debug")',
                'signingConfig = if (System.getenv("CM_KEYSTORE_PATH") != null) '
                'signingConfigs.getByName("release") else signingConfigs.getByName("debug")',
            )
        else:
            text = re.sub(
                r"signingConfig\s*=?\s*signingConfigs\.debug",
                'signingConfig System.getenv("CM_KEYSTORE_PATH") ? signingConfigs.release : signingConfigs.debug',
                text,
            )
    return text


def main(root: Path) -> None:
    app = root / "android" / "app"
    if not app.is_dir():
        sys.exit("android/app not found: run `flutter create --platforms=android .` first")
    manifest = app / "src" / "main" / "AndroidManifest.xml"
    manifest.write_text(patch_manifest(manifest.read_text()))
    for name, kotlin in (("build.gradle.kts", True), ("build.gradle", False)):
        gradle = app / name
        if gradle.exists():
            gradle.write_text(patch_gradle(gradle.read_text(), kotlin))
            print(f"patched android/app/{name}")
    signed = "with your keystore" if __import__("os").environ.get("CM_KEYSTORE_PATH") else "with the debug key"
    print(f"Android ready: Starlit, minSdk {MIN_SDK}, NDK {NDK}, release signed {signed}")


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2])
