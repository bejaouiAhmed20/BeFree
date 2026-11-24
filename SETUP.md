# BeFree V2 – Setup Guide (offline version)

BeFree is a Flutter app for Android and iOS. **No server, no account, no internet needed.**
Everything (check-ins, streak, challenges, events, coins, items, profile) is saved in one private JSON file on the phone.

This version follows `docs/BeFree_V2_Specification.txt` and your three mockups (Home, Challenges, Calendar).

| Path | What it is |
|---|---|
| `lib/screens/` | All screens: `home`, `daily` (check-in, streak, calendar + day details), `challenges`, `events`, `store_screen` (store, item details, inventory/customize), `profile` (profile, edit, achievements, levels, statistics), `settings_screen` (settings, privacy and data, help, about), `misc` (notification center, coin/XP history, search), `onboarding`, `gate` (splash) and `shell` (5-tab navigation) |
| `lib/data/store.dart` | The local data store: loads/saves the JSON file and holds all rules (streak, XP, levels, rewards, challenges, events, shop) |
| `lib/core/theme.dart` | Design tokens from the spec (colours, 18-24 px corners, light and dark) |
| `lib/core/i18n.dart` | English and Arabic text |
| `assets/catalog.json` | Built-in content: challenges, events, achievements, streak levels, store items, reward values |
| `assets/fonts/` | Inter (English), Cairo (Arabic) and Lucide icons, all bundled (open licences included) |

## 1. Install the tools

1. Flutter SDK **3.22 or newer** (Dart 3.4+): <https://docs.flutter.dev/get-started/install>
2. Android Studio (Android SDK + emulator or a USB phone). For iOS you also need a Mac with Xcode.
3. Run `flutter doctor` and fix what it reports.

## 2. Create the platform folders (once)

The zip contains the Dart code, not the generated `android/` and `ios/` folders:

```bash
cd befree
flutter create . --platforms=android,ios --org com.yourname --project-name befree
rm -f test/widget_test.dart
flutter pub get
```

If `flutter create` replaced `lib/main.dart` with the counter demo, copy `lib/main.dart` back from the zip. No permissions are needed.

## 3. Run

```bash
flutter run
flutter build apk --release        # Android release build
```

Optional support e-mail shown under Help: `flutter run --dart-define=SUPPORT_EMAIL=you@example.com`

> **Important:** this code was written without access to a Flutter SDK, so it has never been compiled. Expect to fix a few small compile errors on the first run (usually a typo or a missing import); `flutter analyze` lists them.

## 4. How the app works

- **Home:** greeting, streak card with this week's circles (green check = good day, red X = off day, empty grey = not recorded, ring = today), Yes/No check-in, today's three daily quests (Physical, Mental, Soul), and an event reminder.
- **Check-in:** one per day (Yes or No, optional note and mood, confirmation). A "No" never costs XP or coins; it only ends the current streak. There is no shaming text.
- **Streak:** computed from the real day records. Consecutive good days add up; an off day or a day with no check-in ends the current streak; the best streak is always kept.
- **Calendar:** monthly view with the same circles; tap a day to see its status, completed challenges, achievements and your reflection (editable).
- **Challenges:** Daily / Weekly / Monthly, filtered by Physical / Mental / Soul. Daily quests rotate one per category each day. Numeric daily goals ask "how much?"; weekly and monthly goals count one step per day. You can create your own challenges and see the history (active, completed, expired).
- **Events:** join an event; progress counts your good check-ins inside the event window. Finish, then claim XP, coins and a badge.
- **Store:** avatars, banners, decorations (frames and effects) and badges bought with coins. Inventory and Customize Profile have a live preview. Items are cosmetic only.
- **Profile:** level and XP, coins, streaks, badges, achievements, 10 streak levels (Starter to Unstoppable), statistics with weekly and monthly charts, XP and coin history, notification center, search, help, about.
- **Languages:** English and Arabic (right-to-left). **Themes:** light and dark.

## 5. Where the data is stored and how it is protected

- File: `befree_data.json` in the app's **private** documents folder (path shown in Settings > Privacy and Security).
- Each save is written to a temporary file and then renamed, so a crash cannot corrupt it. The previous version is kept as `befree_data.json.bak`; an unreadable file is kept as `.corrupt`.
- **Nothing is uploaded.**
- Data from the earlier offline version (check-in dates) is converted to day records automatically.

### Backups (important)
Uninstalling the app or losing the phone deletes the data. In **Settings > Privacy and Security**:
- **Export backup**: shows the data as text. Copy it and keep it somewhere safe.
- **Restore from backup**: paste it back (replaces all data).
- **Erase all my data**: wipes everything and returns to the first-run screen.

## 6. Changing content

Edit `assets/catalog.json`, then rebuild.
- `app_settings`: `checkin_xp`, `checkin_coins`, `level_base` (level L starts at `level_base x (L-1)^2` XP), `levelup_coins`, `start_coins` (new data only).
- `challenges`: `category` (physical / mental / soul), `frequency` (daily / weekly / monthly), `target`, `unit_en/ar`, rewards.
- `events`: `duration_days`, `required_days` (good days needed), `start_rule` (`anytime`, `next_monday`, `next_month`), rewards and `reward_item_id` (a badge).
- `achievements`: `condition_type` is one of `success_days`, `streak`, `level`, `challenges`, `events`, `items`.
- `streak_levels`, `cosmetic_items` (store items; `is_available: false` makes a reward-only item; `tag` is `featured`, `new` or `popular`).
- Keep every `id` unique and never reuse one for something else; saved progress refers to ids.
- UI text: `lib/core/i18n.dart` (add each new key to both languages).

## 7. Test checklist

- First launch: intro slides, setup, Home. Close and reopen: your data is still there.
- Check in Yes, then try again (blocked). Check the streak, calendar circles and day details.
- Log progress on a daily numeric quest, a weekly and a monthly challenge (second tap the same day is refused).
- Create a custom challenge. Join an event, check in, claim the reward.
- Buy an item (too few coins is refused), equip it, view the profile. Switch Arabic and dark mode.
- Export backup, erase all data, restore.

## 8. Not included in this offline version

- **Sign-in:** no Google/Apple/email login (no accounts exist). Settings shows a local profile instead.
- **Phone notifications:** reminder choices are saved, but no phone alert is scheduled yet (needs `flutter_local_notifications` and platform setup). Updates appear in the in-app Notification Center.
- **Event leaderboards** and community features need a server.
- **Earlier V1 features** not in the new spec were removed from the UI: goals/counters, ranks, lessons and quizzes, journal, panic button, clans.
- Privacy Policy and Terms are placeholder text: replace them before publishing.
- Backups are copy/paste text; a file export can be added later with `share_plus` / `file_picker`.
