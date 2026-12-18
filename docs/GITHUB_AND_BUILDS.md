# Put Starlit on GitHub and build the apps

## 1. GitHub (no commands needed)
1. Unzip `Starlit-github.zip`. You get a `starlit` folder.
2. Install GitHub Desktop and sign in.
3. File -> Add local repository -> choose the `starlit` folder -> "create a repository" -> Create.
4. Click **Publish repository**. Keep "Private" ticked.

Later changes: unzip the new version over the folder, then **Commit to main** and **Push origin** in GitHub Desktop.

## 2. Build with Codemagic
1. Sign in at codemagic.io with GitHub, then Add application -> pick `starlit` -> "codemagic.yaml".
2. Start new build -> **Android APK** or **iOS test build**.
3. When it's done, download from the build's Artifacts:
   - `Starlit-<version>-build<N>.apk`: install on Android (allow "install unknown apps").
   - `Starlit-unsigned.ipa`: install on iPhone with Sideloadly (cable, free Apple ID, reinstall every 7 days).

## Demo mode
While `lib/firebase_options.dart` is the placeholder, the apps run in demo mode:
log in with +91 99999 00001, code 123456. To use your Firebase project, run
`flutterfire configure`, commit the new `lib/firebase_options.dart`, and rebuild.
