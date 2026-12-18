"""The Android patcher against both templates Flutter generates."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import prepare_android as pa  # noqa: E402

KTS = '''plugins {
    id("com.android.application")
}

android {
    namespace = "app.starlit.starlit"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    defaultConfig {
        applicationId = "app.starlit.starlit"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}
'''

GROOVY = '''android {
    namespace "app.starlit.starlit"
    ndkVersion flutter.ndkVersion

    defaultConfig {
        minSdkVersion flutter.minSdkVersion
    }

    buildTypes {
        release {
            signingConfig signingConfigs.debug
        }
    }
}
'''

MANIFEST = '''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:label="starlit"
        android:name="${applicationName}">
    </application>
</manifest>
'''


def test_kotlin_template():
    out = pa.patch_gradle(KTS, kotlin=True)
    assert 'ndkVersion = "27.0.12077973"' in out
    assert "minSdk = 23" in out
    assert 'create("release")' in out and 'System.getenv("CM_KEYSTORE_PATH")' in out
    assert 'signingConfig = if (System.getenv("CM_KEYSTORE_PATH") != null) signingConfigs.getByName("release")' in out
    assert out.index("signingConfigs {") < out.index("buildTypes {")
    assert pa.patch_gradle(out, kotlin=True) == out  # idempotent


def test_groovy_template():
    out = pa.patch_gradle(GROOVY, kotlin=False)
    assert 'ndkVersion "27.0.12077973"' in out
    assert "minSdkVersion 23" in out
    assert 'signingConfig System.getenv("CM_KEYSTORE_PATH") ? signingConfigs.release : signingConfigs.debug' in out
    assert pa.patch_gradle(out, kotlin=False) == out


def test_manifest():
    out = pa.patch_manifest(MANIFEST)
    assert 'android:label="Starlit"' in out
    assert out.count("android.permission.INTERNET") == 1
    assert pa.patch_manifest(out) == out


def test_main_on_a_fake_project(tmp_path):
    main = tmp_path / "android" / "app" / "src" / "main"
    main.mkdir(parents=True)
    (main / "AndroidManifest.xml").write_text(MANIFEST)
    (tmp_path / "android" / "app" / "build.gradle.kts").write_text(KTS)
    pa.main(tmp_path)
    assert "minSdk = 23" in (tmp_path / "android" / "app" / "build.gradle.kts").read_text()
