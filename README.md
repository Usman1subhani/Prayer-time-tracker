# azan_app

An offline-first Islamic prayer application for Android.

## Features

- Local prayer-time calculation with the `adhan` package
- Prayer times use the timezone and daylight-saving rules at the selected coordinates
- GPS with a short city label or manual coordinates
- GPS coordinates may be resolved to a city through the platform geocoder;
  disclose this in the privacy policy.
- Calculation methods and Hanafi/Shafi Asr preferences
- Per-prayer adjustments and mosque/Jamaat mode
- Next-prayer countdown and daily schedules
- Android prayer notifications and reminders
- Qibla compass
- Voice assistant for in-app commands in English, Urdu, and Roman Urdu, with
  spoken responses
- Adhan and Dua settings
- First-run setup for location, calculation method, Asr preference, and Adhan playback
- Light, dark, and system themes

Time zone boundary data © OpenStreetMap contributors, available under the Open
Database License (ODbL). Boundaries built by
[Timezone Boundary Builder](https://github.com/evansiroky/timezone-boundary-builder).

## Color palette

| Token | Dark | Light |
|---|---|---|
| Primary | `#10B981` | `#0B6B4E` |
| Secondary | `#D4AF37` | `#B48608` |
| Tertiary | `#0D261C` | `#924843` |
| Neutral | `#070E14` | `#1C2522` |

## Audio licensing

The Adhan and Dua recordings in `android/app/src/main/res/raw/` are bundled
local assets. Confirm that you have permission to distribute them before
release. Playback cannot be guaranteed when Android force-stops the app or
restricts background execution.

## Google Play release

The Android application ID is `com.usman1subhani.subhani`. It is the permanent
Play Store identity for this app. Confirm it is the ID you want before the first
upload; changing it later creates a separate app listing.

Release builds use a private upload key and never fall back to the debug key.
Create the key once and keep a secure backup:

```powershell
keytool -genkey -v -keystore android\app\upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `android\key.properties` locally (it is ignored by Git):

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

For signing files stored outside the checkout, set
`$env:SUBHANI_KEY_PROPERTIES` to the properties file path and use an absolute
`storeFile` path inside it.

Build the Play Store bundle with:

```powershell
flutter build appbundle --release --dart-define=ENABLE_ASSISTANT=true --split-debug-info=build\release-symbols
```

Set `ENABLE_ASSISTANT=true` for Play Store builds that include the voice
assistant. The Assistant is enabled by default; use `false` only for builds
that intentionally omit it.

This keeps Dart symbol maps out of the bundle. Archive `build\release-symbols`
for each release so Dart crash stack traces can be symbolized later. This
reduces the upload bundle; Google Play still creates device-specific downloads
that omit the symbol maps. Keep the keystore and both passwords backed up
securely; Play App Signing does not replace the need to protect your upload key.

Before submitting, prepare the Play listing, screenshots, and a 512x512 store
icon; provide a public privacy policy and complete the Data safety and
permissions declarations for location, microphone, notifications, and exact
alarms as applicable. Exact alarms are requested through Android's
`SCHEDULE_EXACT_ALARM` permission; verify that the app's core use qualifies
under current Play policy. Confirm distribution rights for every bundled audio
recording.
