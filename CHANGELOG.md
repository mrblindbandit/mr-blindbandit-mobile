# Changelog

## 2.3.6 (55 iOS) — release candidate, 2026-12-28

- Improve outgoing call feedback, cancellation, and dialer behavior; guard against stale CallKit end requests affecting subsequent calls.
- Connect profile blocking to the server and surface failed report/delete actions.
- Keep encrypted poll and voice sends from falling back unsafely or duplicating messages.
- Keep new private notes local; existing server copies are not removed.
- Hide sender names and subtitles when notification previews are fully hidden.
- Improve feed filtering, pagination, and profile-navigation tests.
- Announce unavailable in-call features and preserve unsent chat drafts when there is no supported chat room.

Status: candidate only; CI, real-device checks, TestFlight processing, and App Store review/publication are not yet verified. Android version unchanged.

## 2.3.5 (54 iOS / 27 Android) — 2026-11-10

- Fixed transcript-fallback voice messages losing the local attachment identity and showing `No attachment id or URL [noURL]`.
- Reused one client message ID from local audio cache through the server echo so the sender can play the recording immediately.
- Removed dead Play controls from genuine transcript-only messages.
- Tagged encrypted voice and file rows with their correct media kind on both platforms.

## 2.3.4 (52 iOS / 26 Android) — 2026-11-09

- Silenced encrypted call-key control traffic on the server contract.
- Added a final iOS fail-closed mapping so a decrypted call-key control payload can never expose its JSON key material in a notification preview.


## 2.3.3 (51 iOS / 25 Android) — 2026-11-09

- Fixed voice attachments that failed when legacy key/nonce fields used standard Base64 or when clear legacy M4A files had no encryption metadata.
- Bound uploaded attachments to sent messages so voice files are retained instead of expiring as temporary uploads.
- Prevented encrypted call-frame keys and nonces from appearing in iOS and Android notification previews.
- Added safe server/app preview fallbacks and notification privacy regression coverage.
- Fixed the iOS compatibility decoder build and synchronized Android release metadata.


All notable changes to **Mr. Blindbandit Mobile** are documented in this file.

This project uses a simple public release sequence. iOS and Android are kept on the same public release line whenever both platforms are part of the release. Earlier entries were reconstructed from repository history so the project has a clean, continuous public record from the initial app through the current release.

---

## [2.3.2] - 2026-11-09 (iOS build 50, Android versionCode 24)

- Voice playback downloads the attachment before demanding key metadata, so legacy clear-m4a voice notes play instead of failing with `missingKey`.
- iOS and Android accept standard base64, base64url, and legacy attachment key/nonce field names while encrypted blobs still fail closed without valid key material.
- New voice and file messages bind their attachment IDs to the sent DM or group message, preventing the server's temporary-upload cleanup from deleting valid message audio after 24 hours.



## [2.0.17] - 2026-10-30 (Android, versionCode 21)

Calls connect on the production Agora user-account grant (`rtc_provider` + `user_account`), with a LiveKit fallback only when the server still returns a LiveKit token. Incoming calls ring the chosen tone and can be answered from the notification. In-call controls and sound settings closer to iOS: audio route, keypad, hold, add person, ambient cues, test tone.

## [2.0.12] - 2026-10-26 (Android)

Android phone-feel parity with iOS TestFlight 2.2.0 (39): optimistic message Sent, Dialer keypad, US dial/ringback that survives LiveKit connect, slim inbox + send-ack + call-number APIs, CallWarmup, Clerk 3.5s token timeout. versionCode 16.

## 2.0.9 (25)
- Voice messages: play and send announce clearly for VoiceOver; failed audio session / decode / upload speak the error. Successful play announces "Playing". Message rows no longer swallow the bubble with a container accessibilityLabel (DM + group).
- Settings → Messages: confirm before send, large bubbles, link previews, auto-play voice, listen once, Magic Tap ends call, voice playback speed.
- Settings → Encryption: passcode, restore from iCloud Keychain, forgot-passcode prefers iCloud restore before destructive reset.
- E2EE calling: send `installation_id` / `X-Installation-ID` on join, end, and device register; ignore "answered elsewhere" CallKit echo for ~8s after this device joins so answering no longer kills the call; hang-up still ends via idempotent `/end`; VoIP `created_at` parsed for stale/EndedCalls; call-key bootstrap retries with VoiceOver status when keys arrive late or are missing; in-call encryption label announced.
- Default ringtone unchanged (Mr. BlindBandit).

## 2.0.8 (24)
- VoiceOver: on a voice message in a DM or group chat, swipe up/down in the Actions rotor now includes **Play** (or **Pause** when that note is playing) as the first action on the message row. Double-tap on the bubble still toggles play/pause.
- Sighted: single tap on a voice bubble plays/pauses (same toggle as VoiceOver).
- Ringtones: **Heat** and **Rise** added (29 s CAF each). Picker shows short names only — Classic, Alt, Night, Pulse, Heat, Rise, Aurora… — never filenames. Stock "Pulse" renamed **Pulse Tone** so BlindBandit Pulse can be **Pulse**. Default stays **Mr. BlindBandit** (file/key unchanged).

## 2.0.7 (22)
- Hide notification previews: Security & Privacy toggle syncs to the App Group; NotificationService shows generic "Message" / sender-only and never a decrypted body. Mute notification sound clears the alert sound locally.
- Groups VoiceOver: voice/poll rows use `.contain` like DMs; empty E2EE voice announces as "Voice message". Actions parity: reply, react, report, unsend, star/pin where APIs exist.
- Group composer: silent send and schedule (1 hour / tonight 8 PM / tomorrow 9 AM), matching DMs.
- Live call captions: VoiceOver announces on/off; announces when speech recognition fails or is unavailable.
- Groups feel faster: optimistic send ("Sending…") plus in-memory group chat/list cache like DMs in 2.0.3+.
- AI/Hood gate audit: Hood/unfiltered remain @kheck-only; shared @AI stays Professional; no paid AI paths in the app.
- Screen-share DRM honesty: in-call VoiceOver note that Apple Music/Netflix/Spotify can block audio (OS limit).
- Ringtones: "Mr. BlindBandit Alt", "Mr. BlindBandit Night", and "Mr. BlindBandit Pulse" (29 s CAF each, fade-in/out) in the picker. Default stays "Mr. BlindBandit"; classic stays "Mr. BlindBandit Classic". Build 23 adds Night + Pulse after 22.

## 2.0.6 (21)
- Calls start instantly: the iPhone call screen appears as soon as you press Call, while the call is set up in the background. Step timings are logged.
- Hanging up now ends the call everywhere and it no longer calls you back: the end is sent with retries, and this iPhone ignores any late ring for a call that already ended.
- New default ringtone: "Mr. BlindBandit". Used for CallKit incoming calls, the call notification fallback and in-app ringing. If you picked a different tone it stays; anyone on the old default moves to the new one. A second tone, "Mr. BlindBandit Classic", is also in the list. The old default is now called "Original".
- Fix: remote participants heard no audio from the phone during screen share. The broadcast share was started with `ScreenShareCaptureOptions(useBroadcastExtension:)` and the default `appAudio: false`, so LiveKit's BroadcastScreenCapturer never enabled the extension's `.audioApp` stream. It now passes `appAudio: true`; app audio is mixed into the microphone track.
- While sharing, the mic track stays published and mute is applied as mixer mic volume 0, so muting doesn't silence the shared audio. Call audio session adds `.mixWithOthers` so media keeps playing during calls.
- Fix: double tapping a voice message in a 1:1 chat with VoiceOver did nothing. The DM message row (App/CommsTabs.swift) used `.accessibilityElement(children: .ignore)`, swallowing the VoiceBubble's own button element and its play/pause default action. Voice rows now use `.contain`.
- Voice playback: real load/download/decrypt/AVAudioPlayer/audio-session errors are logged and shown in Settings > AI > Voice message debug log (previously `try?` hid them); session re-activated on resume; playback speed clamped to 0.5–2x. Tests in AppTests/Release206Tests.swift.
- Fix: devices never registered encryption keys (e.g. @kheck had zero devices). Root cause: `E2EEService.registerIfNeeded` posted `identity_sign_pub`/`identity_dh_pub`/`signed_prekey:{id,pub,sig}`/`prekeys:[{id,pub}]`/`platform`/`suite`/`name`, but the live route `POST /v1/social/keys/devices` has a strict schema (`identity_key`, `signed_prekey`, `signed_prekey_sig` base64url strings; `prekeys: [String]`), so every registration was rejected with HTTP 400, and `bootstrap` swallowed the error with no retry. New `KeyWire` speaks the server format for register, signed-prekey rotation, prekey upload, prekey count and bundles. Registration retries with backoff (5 s to 5 min) and runs again on every launch and sign-in; status is shown in Settings > Security and in the AI debug log.
- Encryption passcode: onboarding step after sign-in plus a prompt for existing users ("Create your encryption passcode", 6+ digits or letters). PBKDF2-SHA256 600k + AES-GCM on device; only ciphertext goes to `PUT /v1/keys/backup`. Restore on a new iPhone or reinstall keeps the same security number; "Forgot passcode" creates new keys, so contacts see the security number changed.
- Security number screen (existing SafetyNumberView): "<name> needs to open the latest app to set up encryption" when they have no keys; a "Mark as verified" toggle; Copy and Share; a VoiceOver read-all with pauses between the 12 groups of five; reachable from the call screen; a per-member list in group info; a green shield next to verified names; banner "Security number with @X changed", which resets verification.
- Call end-to-end encryption: the caller generates a random 256-bit key per call and sends it inside a p256-v1 E2EE message to each participant device (the server only relays per-device ciphertext). LiveKit frame encryption (AES-GCM) covers mic (including shared app audio), camera and screen share. Group calls rotate the key when someone joins or leaves. The call screen shows "End-to-end encrypted" or "Not encrypted: other person needs to update".

## 2.0.5 (20)
- Fix: answering a call failed and the caller's side ended right away. The server's "answered on another device" call_end VoIP push also reached the answering iPhone, which tore down the call it was joining (and then reported the failure back to the caller). The app now ignores call_end for a call it is joining.
- Fix: VoIP call invites only ring when addressed to the signed-in account (callee id/handle checked when present; your own outgoing call never rings you; stale pushes after sign-out are rejected).

## 2.0.4 (19)
- Fix: AI chat refused "play X on Apple Music". Music commands are now parsed deterministically and drive MusicKit directly; the instructions tell the model to always use the appleMusic tool; authorization denied/restricted gives spoken guidance; real MusicKit errors are logged (os_log + Settings > AI > Music debug log).

## 2.0.3 (iOS build 18) - 2026-10-23
- Apple Music in the AI chat: MusicKit tool (play, pause, next, previous, queue, search, library shuffle, now playing) through ApplicationMusicPlayer; accessible Now Playing bar; 30-second previews without a subscription; NSAppleMusicUsageDescription.
- AI web search tool through GET /v1/ai/search (Clerk auth), cited links open in SFSafariViewController, "Needs server update" on 404, "Allow AI web search" toggle (default on).
- Owner-only AI Style (Hood/Professional) plus Unfiltered, gated by the server-reported handle; public @AI always Professional; everyone else Professional.
- Responsiveness: AI prewarm at launch and on composer focus, optimistic send with "Sending…", cached inbox plus last 50 messages of the top 8 chats, send/receive haptics, LiveKit host preconnect when the call button shows.
- Opt-in Cloud AI (Workers AI via /v1/ai/chat, image, transcribe, translate, link-check, quota) with per-feature toggles, replies/images left today, on-device fallback on 429/404.
- Fixed fastlane/WhatToTest.txt (2.0.2 and 2.0.3 notes).

## 2.0.2 (iOS build 17) - 2026-10-23
- AI chat backup and restore via `v1/backups/ai-chat`; backups accept `{ciphertext, metadata, updated_at}` and `{v, blob}`.
- Chat settings: flat server fields (`no_store`, `allow_ai`, `screenshot_alerts`, `allow_view_once`, `admins_only_post`, `require_approval`, `my`) decoded and patched; Allow AI switch enforced; Mute notification sound.
- Message pin/unpin syncs to the server; 404/405 handled gracefully (kept on device, announced).
- Recovery passphrase backup (`v1/keys/backup`) sends and reads both shapes; covered by tests.

## 2.0.1 (16)
- Voice messages: press and hold the mic to record (haptic and "Recording"), lift to send ("Sent"), slide left or use the "Cancel recording" action to cancel. Encrypted upload via the attachment path, with a transcript fallback. Listen-once option and 1x, 1.5x and 2x playback.
- Chat header: the contact or group name opens chat info and settings (VoiceOver: "<Name>, chat settings"). The ⋯ More button is gone; call buttons stay.
- Composer tools (mic, poll, camera describe, AI, emoji, silent send, schedule, settings) are available as VoiceOver actions on the message field.
- Blue Verified checkmark on the profile, chat header, chat list, directory, group members and sender names, decoded from the API's `verified` field.
- The AI chat is a warm, casual friend with encrypted, synced memory. It streams replies to VoiceOver, can speak them, and works hands-free by voice. Foundation Models tools cover chats, drafts, reminders, calendar, contacts, places, translation, photo reading, date math, units, memory and notes, plus @Generable memory digests, content tagging, prewarm, context-window summarizing and fallbacks.
- Polls, folders with a Face ID hidden folder, notes to self, Face ID chat lock in DMs and groups, silent send that really sets the silent flag, live call captions, smart search, daily digest, describe my camera, a SensitiveContentAnalysis blur, AI in groups (@AI, /ai, catch-me-up), duress PIN and an encrypted message history backup with restore.

## 2.0.0 (15)
- End-to-end encryption (p256-v1, CryptoKit) for DMs and groups when the server supports it. Keys sync through iCloud Keychain. Includes safety numbers with QR codes, key-change alerts, padding and signed unsend. Older plaintext chats keep working.
- Security & Privacy in every chat: clear from server, disappearing timers (30s to 90d), relay-only, one-tap Unsend, screenshot and recording alerts, Face ID chat lock, hidden previews, link-preview blocking, metadata strip, view-once, receipt and typing switches, export or delete my data, and a security log. Any feature the server doesn't support yet shows "Needs server update".
- App security: relock timeout, app-switcher blur, jailbreak warning, devices and sessions, and an optional recovery passphrase.
- Edit, star, pin, scheduled and silent send, and invite links with approval, slow mode and admins-only posting.
- On-device AI (Apple Intelligence, iOS 26): a permanent AI chat pinned at the top of Messages, @AI in chats (public or private), catch-me-up, smart replies, rewrite, scam warnings, translation with Original (including Cebuano and Tagalog), dictation, natural voices and action detection. Nothing is sent to a server.

## 1.9.0 (14)
- Calls are logged in Phone > Recents: incoming and outgoing calls, whether answered, missed or declined, with the real name, @handle and audio/video type.
- CallKit end reports wait until iOS has registered the call. The server's call_end push ends the call as remote-ended or unanswered.
- Tapping a Recents entry calls back, including at cold launch.
- Notification taps open the right conversation, group or call. Routing reads every payload shape (deep_link/url/link, conversation_id/conversationId/c/thread_id, aps thread-id, group_id, call_id, nested data/payload, or sender handle only), survives cold launch and the Face ID lock, and logs key names only.
- Every message has its own VoiceOver status line under it, in DMs and groups ('Sent/Delivered/Read <time>', 'Read by …'), which updates live. Incoming messages get a time line. The group typing indicator is polled and announced. UI test added.

## [1.9.0 iOS (13)] — 2026-10-23

### Added
- CallKit calling: native incoming call screen (also on the lock screen), Recents with real names (never IDs), answer, decline, hold, mute and video from the system UI, Blind Bandit ringtone, PushKit VoIP pushes, and call back from Recents and Siri.
- Voice and Video buttons in each conversation's top bar.
- Video calls with your own and the other person's video, flip camera, in-app screen share, and switching between voice and video mid-call.
- Group calls with a grid, active speaker highlight, joined/left announcements, add people mid-call, raise hand, in-call chat, mute and quality indicators, an audio output picker, pin video, mute someone just for you, and admin remove.
- Groups tab (replaces Chronicle, which moved to More > Read and listen): create and name a group, group chat with typing, members, admins, rename, add or remove members, leave, delete, group voice and video calls, missed group calls.
- People directory with Message, Call and Video.
- Full-screen incoming call screen. Magic Tap answers or ends the call (setting), and mute is in Actions.
- Status under your messages ("Sent", "Delivered", "Read 5:08 AM", "Read Yesterday 9:14 PM"), included in VoiceOver labels and announced when it changes. Typing bubble, which respects Reduce Motion.
- Tapping a notification opens the right conversation, group or call from a cold start, the background or the foreground, waiting for Face ID first.
- VoiceOver Actions and long-press menus on conversations (timed mute, pin, read/unread, call, video, archive, delete, block, report), on messages (reply, copy, react, read aloud, forward, delete for me, report, show time sent and read), on call participants and on calls. Rotors for unread messages, their messages and my messages.

### Changed
- Version 1.9.0, build 13. Android paused for this release.

## [1.8.0 Android] — 2026-10-23

### Added
- Messages and Calls tabs (Create moved to More > Creator tools), unread badge from the server's unread count.
- Messages: pull to refresh, error state with Retry, 5-second live thread refresh, mark read on open, mark unread, TalkBack announcements for new messages, Sent/Delivered/Read receipts, typing indicator, read-receipt setting synced with the server, new message by @username, offline send queue, drafts, pin, mute, search, reply with quote, copy, share, read aloud with speed, notification center with Mark all read.
- Calls: dial by @username, 45-second ring timeout, failed calls always ended on the server, mute/speaker/camera/end controls, call history with All/Missed filter and Call back, favourites, report a call.
- Report users, messages and calls; block and unblock with a Blocked accounts list.
- Optional biometric/screen-lock app lock (asks on cold launch only).
- Push notifications open the right conversation or call.

### Changed
- Edge-to-edge: removed the deprecated status bar theme attribute, activity 1.10.1 `enableEdgeToEdge()`, and inset padding on full-screen views.
- R8 optimisation stays on (`proguard-android-optimize.txt`, minify and resource shrinking); mapping uploaded with the release.

## [1.8.0 iOS] — 2026-10-23

### Fixed
- Messages inbox showed nothing: the conversation list returns `verified` as 0/1 and the app required true/false, so the whole list failed to decode. Booleans are now decoded leniently.
- Outgoing calls that fail now always send end to the server, so they no longer stay "ringing".

### Added
- Dedicated Messages and Calls tabs (Create moved to More > Creator tools).
- Messages: 5-second live refresh, unread dots and tab badge, read receipts, pin, mute, mark unread, conversation and in-thread search, reply with quote, copy, share, read aloud with speed, drafts, offline send queue, username check, notification center.
- Calls: server call history with call back, missed filter, favorites, ringback with 45-second no-answer end, speaker control, full-screen in-call controls, report a call.
- Blocked accounts list with Unblock.

## [1.7.1 Android] — 2026-10-03

### Added

- Google Play release bundle workflow (`release-aab.yml`): an AAB signed with the Play upload key from
  GitHub secrets, with signer, versionCode and targetSdk checks.
- Release signing reads `ANDROID_UPLOAD_*` environment variables (keystore file or base64) and stays
  unsigned when they are absent.

### Changed

- Android versionCode 8, versionName 1.7.1 (first Google Play upload).

---

## [1.7] — 2026-09-26

### Fixed

- Calls and messages work again on both platforms. The apps now use the live `/v1/social/*` endpoints
  with usernames and unwrap the API's `{ success, data }` envelope.
- Account deletion now calls `POST /v1/privacy/delete`, then deletes the Clerk user and erases local data.
- Push tokens are registered with the Blindbandit API (iOS APNs; Android FCM once Firebase is configured).
- iOS video calls now show the remote and local video.
- An active call survives tab changes because one communications service is shared app-wide.

### Added

- Report (person or message) and Block, with confirmation, in every conversation (Guideline 1.2).
- A full Settings screen on both platforms: account, sign-out, delete account, notifications,
  accessibility (haptics, speech feedback and rate, high contrast, reduce motion), audio and calls,
  appearance, privacy and data, legal, support, about, and open-source licenses.
- A shared design system (Dynamic Type / sp text, 44–48 pt targets, high-contrast themes).
- Android release signing from environment variables or CI secrets, a Gradle wrapper, and instrumented tests.
- A CI placeholder-content gate (`scripts/check-placeholders.sh`).

### Removed

- The first-launch mass permission request. Permissions are now asked in context.
- Unused Photos and Bluetooth permission strings (iOS), and the iPad device family.
- Developer-only screens and text (site keys, owner token, SDK status rows).
- The non-functional phone keypad.

---

## [1.6] — 2026-09-18

### Added

- Production communications services on iOS and Android backed by authenticated Blindbandit API requests.
- Server-issued, short-lived LiveKit room grants for voice/video calls.
- Server-backed conversation/message loading and send flows.
- First-launch native permission onboarding.
- iOS `PrivacyInfo.xcprivacy` privacy manifest.
- Source-side Sign in with Apple enablement and entitlement on iOS.
- Production account-deletion services for app/auth data flows.
- Android API 36 target and unsigned release-AAB validation in CI.

### Changed

- Canonical release moved to **iOS 1.6 build 6** and **Android 1.6.0 versionCode 6**.
- Connect surfaces now use the production communications layer rather than local/demo DM state.
- LiveKit access is obtained from authenticated server flows; the shipping source no longer includes a reusable/test participant-token fallback.
- Android toolchain moved to AGP 8.10.1 / Gradle 8.11.1 with SDK 36 validation.
- CI artifacts renamed for v1.6 and expanded to include Android unsigned release-bundle validation.
- README, release process, integration notes, secrets examples, and store-compliance documentation updated to match v1.6.

### Removed

- Legacy iOS and Android LiveKit scaffold services.
- Legacy local/demo direct-message stores.
- Obsolete scaffold-token configuration from client examples and secrets bridges.

### Fixed

- iOS and Android unit tests that still asserted the v1.5 release number.
- Stale v1.5 documentation and release metadata references in current-release guidance.

### Security

- Calls/messages require the active Clerk-authenticated production path.
- Reusable Clerk secrets, LiveKit API credentials, OAuth client secrets, signing credentials, APNs private keys, and Firebase service credentials remain server/build-infrastructure only.
- First-party HTTPS host restrictions remain enforced for in-app web content.

---

## [1.5] — 2026-09-18

### Added

- LiveKit Connect scaffold: real Room.connect using gitignored scaffold token (falls back to POST /v1/livekit/token when available); TEST SCAFFOLD UI labeling.
- Full Connect DMs: 1:1 threads, text + attachments + hold-to-talk voice notes over LiveKit data packets, typing + sent/delivered/read receipts, local thread persistence.
- Connect UI sounds + haptics (ringback, selectable ringtones including ambient pack, notification tones, call/DM event feedback) with Settings toggles and pickers.
- Auth: Google + email primary; Sign in with Apple and Phone OTP feature-flagged off (Clerk Production: Apple/Phone disabled).
- About Us: Privacy Policy (https://mrblindbandit.net/privacy), Terms, Support mailto:business@mrblindbandit.net, version 1.5.
- Brand visuals: gold loader, call background, DM empty-state art; App Icon source from gold/black mark.
- Clerk authentication onboarding with **Continue with Apple**, **Continue with Google**, and **Continue with email** before unlocking the main app (App Store Guideline 4.8).
- In-app **Delete account** path with web confirmation (App Store Guideline 5.1.1).
- LiveKit Connect hub: voice calls, video calls, messaging, and voice notes (record / play / send) on iOS and Android.
- Listen hub with Spotify, Apple Music, Amazon Music, Audiomack, YouTube Music, SoundCloud, Tidal deep links plus first-party music pages and on-device pins.
- More hub: profile, account, website shortcuts, legal links, share, sign out, settings.
- Musician Studio tools: metronome, key/BPM helper, setlist notes, release checklist, lyric scratchpad, loudness tips, cover size checker, hashtag/blurb helper, capo/transpose, practice timer (Android mirrors core set).
- Branded spinning Blindbandit Records gold logo loaders and progress overlays on both platforms.
- Privacy Policy and Terms of Use links in auth, Settings, and More.
- Secrets scaffolding via gitignored `Secrets.local.swift` / `Android/local.properties` with `Config/Secrets.example`.
- Store compliance notes (export encryption, Play Data safety, Sign in with Apple entitlement).

### Changed

- Canonical public release version aligned to **1.5**.
- iOS version set to **1.5 (build 5)**; Android **1.5.0 (versionCode 5)**.
- Main navigation: **Home · Create · Connect · Listen · More** (Settings via More).
- Camera / microphone usage strings updated for voice/video calls and voice notes; Bluetooth usage for call headsets.
- Settings reorganized: Account, Communications, Notifications, Appearance & media, Permissions, Browser, Accessibility, Privacy & security, Legal & compliance, About.
- CI artifact names and release documentation updated for 1.5.

### Accessibility

- VoiceOver labels/hints on auth, Connect, Listen, More, musician tools, and loaders.
- TalkBack content descriptions, headings, live regions, and 48dp touch targets on new Android surfaces.
- Reduced-motion respected by spinning / pulsing brand loaders.

### Security

- Clerk publishable key and LiveKit URL only in client; secret keys and LiveKit API secrets remain server-side.
- Short-lived LiveKit tokens via secure config pattern (scaffold token gitignored).
- First-party HTTPS URL policy unchanged for in-app WebView.

---

## [1.4] — 2026-09-15

### Added

- Native creator-tool hub on iOS.
- Native audio-conversion workflow on iOS.
- Native art-track generation workflow on iOS.
- Expanded native creator utility collection.
- Native creator toolkit tab on Android.
- Twenty additional native Android creator utilities.
- Versioned, professional CI artifact filenames for both platforms.
- Formal release/versioning checklist in `RELEASING.md`.
- Canonical project changelog.

### Changed

- Canonical public release version aligned to **1.4**.
- iOS version set to **1.4 (build 4)**.
- Android version aligned to **1.4.0 (versionCode 4)**.
- Public app naming standardized to **Mr. Blindbandit**.
- README rewritten around the current cross-platform product, distribution status, accessibility model, security model, and release discipline.
- CI artifact names updated from stale 1.3 labels to 1.4.
- Android CI SDK setup hardened for more reliable builds.

### Fixed

- Swift continuation/compiler issues in native iOS media tools.
- Version-label mismatch where the iOS binary reported 1.4 while GitHub artifact/documentation labels still reported 1.3.
- Android release metadata lagging behind the current release line.

---

## [1.3] — 2026-09-14

### Added

- Native Android application built with Kotlin and Jetpack Compose.
- Android System WebView integration for trusted first-party content.
- TalkBack-focused navigation and semantics.
- Android camera, microphone, notification, and file-picker permission handling.
- Firebase Cloud Messaging scaffolding.
- Android adaptive launcher icon and branded loading experience.
- Expanded native iOS settings and accessibility preferences.
- Branded pulsing logo, waveform loader, and progress presentation.
- VoiceOver page-load announcements.
- Reduced-motion support.
- iOS and Android CI pipelines with tests and downloadable build artifacts.

### Changed

- Project expanded from an iPhone companion into a two-platform mobile codebase.
- First-party web routing and security policy hardened on both platforms.
- Native settings expanded to expose accessibility, privacy, browser, permission, and app-version information.

### Security

- Continued separation of mobile-client configuration from reusable backend secrets.
- Trusted-domain rules limited in-app browsing to approved first-party HTTPS hosts.

---

## [1.2] — 2026-09-14

### Added

- APNs registration framework.
- Native notification permission controls.
- Camera and microphone capture/permission infrastructure.
- Native file-upload support for website workflows.
- Branded launch experience and app icon assets.
- Pull-request build validation.

### Changed

- Native mobile capabilities expanded beyond basic web navigation.
- Device permissions moved behind explicit operating-system controls.
- Build validation became part of the development workflow.

---

## [1.1] — 2026-09-14

### Added

- Native tab-based navigation.
- Device-owner authentication / biometric lock support.
- Authenticated website companion flows.
- Initial native settings and security-oriented app shell improvements.

### Changed

- The project moved from a minimal wrapper toward a structured native companion application.

---

## [1.0] — 2026-09-14

### Added

- Initial Mr. Blindbandit iOS application.
- Swift/Xcode project configuration.
- First-party website companion experience.
- Initial unsigned iOS build packaging.
- Foundation for later native navigation, permissions, accessibility, and creator features.

---

## Release policy

For every future release, update the source versions, build numbers, CI artifact names, README release table, and this changelog in the same release commit or pull request.

See `RELEASING.md` for the release checklist.

## 2.1.0 (build 30) — Flagship native Bandit Feed

See FLAGSHIP_CHANGES.md for the full numbered list (~103 features): native Bandit Feed (swipe-like, VoiceOver actions, composer drafts, reactions, comments, bookmarks, mute/hide), fatter Settings (Feed/AI/privacy/notif/appearance/security), AI internet search via `/v1/ai/search` + Foundation Models upgrades, WebView shells replaced with native hubs (Safari only for explicit external opens). Profiles/Bites/Admin/calls/messaging retained.
