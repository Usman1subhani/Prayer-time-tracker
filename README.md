# azan_app

An offline-first Islamic prayer application for Android.

## Features

- Local prayer-time calculation with the `adhan` package
- GPS or manual coordinates
- Calculation methods and Hanafi/Shafi Asr preferences
- Per-prayer adjustments and mosque/Jamaat mode
- Next-prayer countdown and daily schedules
- Android prayer notifications and reminders
- Qibla compass
- Local voice-command assistant
- Adhan and Dua settings
- First-run setup for location, calculation method, Asr preference, and Adhan playback
- Light, dark, and system themes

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
