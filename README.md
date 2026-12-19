# Dost — Multilingual Voice Personal Assistant (Android)

Native Kotlin & Jetpack Compose rewrite of **Dost v3.4.0** (`Ali249249b/personal-assistant`).

## Features

- **32 Languages with Full RTL/LTR Support:** Urdu (`ur`) default, Hindi, English, Arabic, Punjabi, Pashto, Sindhi, Bengali, Turkish, Persian, French, German, Spanish, Italian, Portuguese, Russian, Chinese, Japanese, Korean, Indonesian, Malay, Thai, Vietnamese, Tamil, Telugu, Marathi, Gujarati, Kannada, Malayalam, Nepali, Uzbek, and Kazakh.
- **Splash & Onboarding:** Cosmic navy splash screen, Roman Urdu Permissions & Privacy overview pages, and local identity setup (user name & assistant name).
- **Dashboard & Animated Voice Orb:** Pulsing orbital voice assistant orb with live waveform, greeting, real battery reading, Open-Meteo city weather (no API key or location permission needed), quick actions, and offline command chips.
- **Offline Voice Commands:** Time, date, Urdu jokes, Ayat, Hadees, Aqwal, Urdu/numeric math, voice notes & reminders, web search, opening apps/sites, and dial/SMS intents.
- **Camera & Gallery Vision (`Scan`):** Camera capture (via `FileProvider` + runtime `CAMERA` permission) and zero-permission Android Photo Picker sent to Gemini Vision when an API key is configured.
- **Notes & Reminders (`Memories`):** Local persistent DataStore storage with add dialogs, optional `TimePicker`, count badges, and delete controls.
- **Chat:** Multi-turn conversation bubbles with auto-scroll and optional Gemini Chat history (up to 20 turns).
- **Voice Synthesis Chain:** Microsoft Edge Read Aloud neural voices, optional Gemini TTS, Google Translate TTS HTTP fallback, and native Android `TextToSpeech` with pitch/rate sliders and 3 presets.
- **Settings & Privacy:** Searchable 32-language picker, optional BYOK Gemini API key stored locally on device, voice settings, online voice toggle, and optional foreground background service (`DostBackgroundService`).

## Build

Standard Android Gradle (Kotlin DSL) project targeting SDK 36 (minSdk 24) with JDK 21 and AGP 9.1.1.
