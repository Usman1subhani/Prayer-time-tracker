# Azan Plus Dua — Google Stitch UI Brief

Copy the prompt below into Google Stitch. It describes the app as it exists,
the screens that need visual redesign, and the behavior the redesign must
preserve.

---

## Copy/paste prompt for Google Stitch

Redesign the existing **Azan Plus Dua** mobile app as a polished, premium-feeling
Islamic prayer companion. Create a coherent, production-ready UI for both light
and dark themes. Prioritize calm, clarity, trust, accurate prayer information,
and dignified treatment of Arabic content. This is a visual redesign of an
existing functional app: preserve the features and flows below; do not invent
features, data, accounts, subscriptions, social integrations, or remote
services.

### Product and platform

- Product name: **Azan Plus Dua**.
- Primary use: local prayer-time calculation, prayer reminders and optional
  Adhan/Dua playback, Qibla direction, and a voice assistant for app actions.
- Design mobile-first for a portrait Android phone. Make layouts responsive to
  small phones, larger phones, tablets, and web without changing the product
  hierarchy. Use safe areas and scrolling rather than clipping controls.
- The default app has five persistent bottom destinations: **Home**,
  **Prayers**, **Qibla**, **Assistant**, and **Settings**. A release
  configuration may hide Assistant, leaving four destinations.
- Settings opens two pushed sub-pages: **Adhan Audio** and **Dua After Adhan**.
  Keep an obvious back affordance on both.
- The app calculates prayer times on-device from saved coordinates and the
  chosen method. Do not design it as a live server dashboard or claim a network
  sync.
- Use clear, familiar English UI labels. Some screens include Arabic scripture
  and Urdu content; ensure Arabic/Urdu can render RTL and wrap correctly.
  The voice assistant recognizes English, Urdu, and Roman Urdu, but there is no
  in-app language selector.

### Visual direction

Create a restrained, editorial Islamic visual identity rather than a generic
dashboard:

- Use deep forest/jade green and warm antique gold as accents. Use warm ivory,
  subtle sage, and soft neutral surfaces in light mode. Use near-black
  blue-green/forest surfaces in dark mode, not pure black.
- Existing theme color roles to preserve or thoughtfully refine:
  - Dark: primary emerald `#10B981`, secondary gold `#D4AF37`, deep-green
    tertiary `#0D261C`, background `#070E14`, surface `#111A20`, raised surface
    `#1B272D`.
  - Light: primary green `#0B6B4E`, secondary ochre/gold `#8A6A00`, tertiary
    sage `#4E6A58`, background `#F3F5EF`, surface `#FFFEFA`, raised surface
    `#E8EEE6`.
- Gold is an accent for selected states, small icons, dividers, and important
  highlights—not a large text/background fill that reduces readability.
- Use a consistent spacing scale (for example 4/8/12/16/24/32 dp), rounded
  cards, light elevation or tonal separation, and clear content hierarchy.
  Existing cards use about a 20 dp radius; fields are about 14 dp.
- Prefer crisp, calm surfaces over excessive blur, glass effects, ornamental
  gradients, glows, or dense decoration. Use subtle geometric Islamic motifs
  only as quiet background texture.
- Choose a highly legible sans-serif for UI and a refined Arabic typeface for
  Arabic text. Keep Arabic line height generous and use correct RTL alignment.
  Do not use decorative display lettering for settings, times, or controls.
- Maintain accessible contrast in both themes, large readable prayer times,
  visible focus/selected/error states, and touch targets of at least 48 dp.
  Avoid communicating a state using color alone. Design for system text scaling.
- Keep time formatting consistent with the app's current 12-hour AM/PM display.
  Use tabular numerals for countdowns and time values.
- Use the supplied logos and image assets where appropriate; do not replace the
  brand mark or invent a new one. Available images:
  `lib/assets/Images/Azan&Dua_logo_light.png`,
  `lib/assets/Images/Azan&Dua_logo_dark.png`,
  `lib/assets/Images/subhani_logo_dark.png`,
  `lib/assets/Images/subhani_splash_mark.png`,
  `lib/assets/Images/onboarding_mosque_interior.jpg`, and
  `lib/assets/Images/onboarding_geometric_pattern.png`.
- The existing splash contains stale promotional/version text. Do not repeat
  claims such as “Enterprise Spiritual Suite” or hard-code a version number in
  the redesign.

### Screens and required content

Design each of these screens in both light and dark mode. Include realistic
loading, empty, selected, listening/playing, permission-denied, and error
states where applicable.

#### 1. Startup splash

- A short branded launch screen before onboarding or the main app.
- Center the supplied theme-appropriate logo, product name **AZAN PLUS DUA**,
  and a short, factual prayer/Adhan companion tagline.
- Keep the presentation quiet and uncluttered; do not add sign-in or marketing
  flows.

#### 2. First-run onboarding (three pages)

The onboarding is a three-step, horizontally paged flow with explicit buttons
(users do not swipe between pages):

1. **Welcome:** supplied logo, product name, Arabic verse already present in
   the app, its English meaning/reference, and a prominent “Begin your journey”
   action.
2. **Benefits:** existing mosque-interior image, a concise explanation of
   prayer-time/location setup, automatic Adhan and optional Dua after Adhan,
   plus “Continue” and “Restore settings” actions. Restore completes setup
   only when a usable saved location exists; otherwise show a clear message.
3. **Personalize your schedule:** location selection, calculation authority,
   Asr jurisprudence, automatic Adhan preference, and a final setup action.

The location card must support:
- Use GPS/current location, with a clear locating/progress state and a useful
  permission or service error.
- Search by city/place name.
- Manual latitude and longitude entry.
- Show the saved place and coordinates when available; show the Qibla bearing
  if it can be calculated.

Calculation authority choices are: Muslim World League, Egyptian General
Authority, University of Islamic Sciences Karachi, Umm al-Qura (Makkah), Dubai,
Qatar, Kuwait, Moonsighting Committee, Singapore, Turkey, and North America
(ISNA). Asr choices are Hanafi (2x shadow) and Shafi'i/Maliki/Ja'fari/Hanbali
(1x shadow). Automatic Adhan is a simple on/off choice. A location is required
before setup can finish.

#### 3. Home

Make the next prayer the primary focus, with a compact brand header and
location access:

- Header: product mark/name, “Home”, settings shortcut, tappable location name,
  and a small location source indicator (GPS/manual/not set).
- Gregorian date and Hijri date in one balanced card. Note that the Hijri date
  advances at local Maghrib; show Jumu'ah on Fridays.
- A prominent **Upcoming Prayer** card with prayer name and Arabic name, local
  time, time remaining/countdown, progress to the next prayer, and a truthful
  Adhan enabled/off status. Show a configured Jamaat time when available.
- **Today's Schedule** with Fajr, Sunrise, Dhuhr, Asr, Maghrib, and Isha.
  Clearly identify the next prayer and passed prayers. Show Arabic prayer names
  and configured Jamaat times when applicable. Include a “Full schedule” action
  to open Prayers.
- Two compact night-time cards: **Islamic midnight** and **Last third**.
- A Qibla summary card with location, bearing in degrees, and compass direction.
- If no location exists, replace schedule content with a useful location
  prompt/action; do not show fabricated times.

#### 4. Prayers (full daily timetable)

- Header “Prayer Times”, today's date, and a settings shortcut.
- An editable calculation-method chip that also indicates the selected Asr
  rule (Hanafi or standard).
- A **Daylight trajectory** card showing current phase (night/dawn/daylight),
  a simple sun path, sunrise, solar noon, Asr, sunset, daylight duration or
  sunrise countdown, and Qibla bearing. The visualization must stay
  understandable and secondary to exact times.
- A location/timetable context card; show a configured next Jamaat time when
  available.
- A clear list of Fajr, Sunrise, Dhuhr, Asr, Maghrib, and Isha. Highlight the
  next prayer, mark passed items, distinguish Sunrise from the five obligatory
  prayers, and show each prayer's Arabic name and Jamaat time when configured.
- **Night vigil & Qiyam intervals** with Islamic midnight and last third.
- If location is not set, show a location-required empty state with an action
  to Settings.
- The calculation-method selector is a simple scrollable selection sheet/list
  with a clear selected indicator; do not add a search field.

#### 5. Qibla Direction

- A large, legible compass as the visual hero. Show north/east/south/west,
  heading ticks, a clear Qibla marker, and the bearing. The compass rotates
  with device sensors; do not use a static decorative dial in place of the
  instrument.
- Show whether the phone is near the Qibla direction (alignment is within about
  3 degrees), and clear instructional states when calibrating, readings are
  unstable, or sensors are unavailable.
- Guidance: hold flat with screen facing up, or upright with the back pointing
  toward the marker; move in a figure-eight to recalibrate.
- **Observer location** card: place name, coordinates, distance to the Kaaba in
  km, and Qibla bearing.
- **Sensor precision & level** card: sensor status, phone tilt in degrees,
  magnetic field in µT, and a **Haptic alignment pulse** toggle.
- Include the existing Arabic scripture/reference card without making it
  visually compete with the compass.
- Actions: **Copy bearing** and **Change location**. Disable copy when no
  bearing is available. If no location exists, make that requirement obvious.

#### 6. Voice Assistant

- Header “Awaz se madad” (voice help).
- Main states: ready, listening, processing, speaking/responded, microphone
  permission denied, speech recognition unavailable, and no speech/error.
- Large accessible primary microphone button; while listening it becomes
  **Stop listening**. Listening may continue up to 60 seconds and normally
  stops after 5 seconds of silence; do not depict always-on/background
  listening.
- Show live recognized words under “Aap ne kaha” and the assistant's text
  response under “Jawab”. The assistant also speaks its response when TTS is
  available.
- Keep useful examples such as “Shafi ko Hanafi kar do”, “Volume barha do aur
  Azan ke baad dua band kar do”, and “Agli namaz ka waqt batao”.
- It can navigate Home/Prayers/Qibla/Settings and nested Adhan/Dua screens;
  update supported prayer, location, Jamaat, reminder, theme, Qibla haptic,
  Adhan audio, and Dua settings; play/copy supported in-app audio/text; and
  report the next prayer.
- Multi-step requests run sequentially. Show partial success and failures
  plainly; never claim an action succeeded unless it did.
- Quran playback, camera control, and Instagram posting are not app features.
  Present these as unavailable if requested; do not create UI implying that
  they work.

#### 7. Settings

Use one well-structured, scrollable page with clear section headings and
scannable rows:

- **Location:** saved name and coordinates; tap to open location options.
- **Prayer times:** calculation method; Asr jurisprudence options with concise
  1x/2x explanation; **Jamaat / mosque mode** toggle. When Jamaat mode is on,
  expose per-prayer Jamaat time rows for Fajr, Dhuhr, Asr, Maghrib, and Isha,
  each with choose-time and clear actions. An **Adjust prayer times**
  expansion has one-minute decrement/increment controls and displays each
  prayer's current minute adjustment.
- **Adhan & Dua:** summary rows opening Adhan Audio and Dua After Adhan.
- **Notifications:** prayer notification toggle, reminder-before-prayer
  choices 5, 10, 15, or 30 minutes, and a notification-permission action.
- **Hijri calendar:** informational row explaining the Umm al-Qura calendar
  and Maghrib date transition.
- **Appearance:** segmented System / Light / Dark control; switching mode
  updates the entire app immediately.
- **About Azan Plus Dua:** developer, installed version/build, rate, share, and
  privacy-policy actions.
- **Battery settings:** concise Android advisory that battery restrictions can
  delay prayer reminders or Adhan playback.

Use clear summaries and switch states. Do not bury essential settings in
ambiguous icons. External links/sharing may show a launch/error state.

#### 8. Adhan Audio

- App bar title **Adhan Audio** with back navigation.
- **Playback Volume** card: 0–100% slider, percentage, volume-down/up icons.
- **Recitation Format** selector: **Complete Azan** or **2 Lines** (first two
  lines). Selecting a format filters the recording list and uses a valid
  recording for that format.
- **Automatic Adhan** on/off toggle with a short explanation.
- **Azan Mu'adhin** recording list, with selected state, name, and individual
  play/pause preview:
  - Complete: Al-Aqsa Azan, Faisal Masjid Azan, Makkah Azaan, Madina Azan.
  - 2 Lines: Al-Aqsa Azan, Makkah Azaan, Makkah Azaan 2, Madina Azan.
- **Dua After Azan** row with preview control and navigation to its detail page.
- **Play Dua after Adhan** automatic-playback toggle.
- Distinguish selecting a recording from previewing it. Use clear playback and
  error states.

#### 9. Dua After Adhan

- App bar **Dua After Adhan** and an accessible **Copy Arabic Dua** action.
- Intro card indicating this is a recommended supplication after Adhan.
- Hadith/reference card (Sahih al-Bukhari 614) with concise explanatory copy.
- Segmented content selector: **All**, **Arabic**, **Phonetic**, **Meaning**.
- Show Arabic dua centered, large, RTL; phonetic pronunciation; English meaning;
  and Urdu meaning, right-aligned RTL. “All” shows all sections.
- **Dua recitation** audio player with play/pause, elapsed and total time,
  seek slider, and visible playback error.
- **Automatic playback after Adhan** toggle.
- Preserve the supplied text and recording; do not create extra duas or claim
  Quran browsing/playback.

### Dialogs, sheets, and state behavior

Design matching components for:

- Location options bottom sheet: **Use current location** and **Enter
  coordinates manually**.
- Location form: city/place, latitude, longitude, cancel, search/save, input
  validation and geocoding/GPS error.
- Calculation authority picker with selected indicator and all 11 methods.
- Jamaat time picker and per-prayer clear state.
- Exit confirmation with Stay / Exit.
- Microphone-denied and speech-unavailable feedback in the Assistant.
  Notification permission is requested from Settings. System permission
  dialogs are OS-owned; do not invent a separate permissions onboarding flow.

Settings, prayer schedules, and theme are saved locally. Prayer notifications
are scheduled for the next 30 days on Android. Automatic Adhan and Dua depend
on Android background behavior and user permissions; use honest enabled,
disabled, and permission-required states rather than a fake “live sync”
indicator.

### Deliverables requested

Produce a cohesive screen set and reusable component system for:

1. Splash and all three onboarding pages.
2. Home, Prayers, Qibla, Voice Assistant, and Settings.
3. Adhan Audio and Dua After Adhan sub-pages.
4. Location sheet/form, method picker, time picker context, permission/error
   states, and exit dialog.
5. Light and dark themes for every core screen and shared component.

Keep the same content hierarchy and navigation. Use realistic sample values in
mockups, but do not hard-code them into the app UI or make up prayer times.
Mark sample values as placeholders in the handoff, not as app labels. Use
components that can be implemented with Flutter Material 3: cards, list rows,
chips, segmented controls, sliders, switches, dialogs/sheets, progress
indicators, and bottom navigation.

---

## Verified project reference

This section is supporting context for the designer; the prompt above is the
copy-ready brief.

### Existing architecture and behavior

- Flutter app, app title **Azan Plus Dua**; Android is the primary target.
- Five main destinations are built into an `IndexedStack`; nested audio and Dua
  pages are pushed routes.
- Settings are persisted locally. There is no account or cloud profile.
- Prayer calculations use saved coordinates, a selected calculation method,
  Hanafi/Shafi Asr rule, minute adjustments, and optional Jamaat times.
- Location can come from GPS, a geocoded place name, or manually entered
  coordinates. Qibla bearing is calculated from location.
- Notifications are scheduled for prayer reminders and prayer start; Android
  also handles Adhan/Dua audio scheduling. Exact alarm and notification
  permissions may be needed.
- The voice assistant uses device speech recognition and text-to-speech. It is
  not a general-purpose agent and cannot operate other apps.

### Design source files

- Main shell/navigation: `lib/features/navigation/app_shell.dart`
- Theme tokens: `lib/core/app_theme.dart`
- Persisted settings: `lib/core/app_settings.dart`
- Onboarding: `lib/features/onboarding/onboarding_screen.dart`
- Main screens: `lib/features/home/home_screen.dart`,
  `lib/features/prayer_times/prayer_times_screen.dart`,
  `lib/features/qibla/qibla_screen.dart`,
  `lib/features/assistant/assistant_screen.dart`,
  `lib/features/settings/settings_screen.dart`
- Nested screens: `lib/features/settings/azan_audio_screen.dart`,
  `lib/features/settings/dua_after_screen.dart`
- Prayer logic and calculation choices:
  `lib/features/prayer_times/prayer_calculator.dart`
- Audio names/formats: `lib/core/adhan_audio_catalog.dart`
- Arabic Dua source: `lib/core/dua_content.dart`
- Notification behavior: `lib/core/notification_service.dart`

The README still describes the voice assistant as “coming soon,” but the
current app contains a working assistant screen, parser, and executor. Use the
current Dart UI and feature code as the source of truth for this brief.

