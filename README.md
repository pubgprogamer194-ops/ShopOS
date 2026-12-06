# ShopOS

A native shopkeeper OS for the counter and the pocket. One Flutter codebase compiles to
**Android (.apk)**, **iOS (.ipa)** and **Windows (.exe)** — no web view, no browser shell.

![ShopOS](docs/icon-512.png)

## What is inside

| Area | What it does |
| --- | --- |
| **Today** | Sales, receipts, gross profit, expenses and net for the day; 7-day bar chart; best sellers; low-stock list with one-tap restock; recent receipts. |
| **Sell** | Scanner-ready search (barcode, serial or name), camera scan, quick product grid, cart with quantity steppers, discount, tax, cash/card/online, change calculator, held sales, printable receipt. |
| **Stock** | Add, edit and remove products with barcode + serial, price, cost, stock and reorder level; low-stock filter; stock value. |
| **Receipts** | Every sale saved, searchable, reopenable as a paper receipt, refundable (stock returns automatically). |
| **Expenses** | Rent, utilities, salaries, stock purchase, transport and other; monthly total and net. |
| **Team chat** | Shared room with text, photos, video and voice notes, recorded and played back in the app. |
| **Cameras** | Live preview of every attached camera, unlimited-length recording to disk, saved clips with playback and delete, activate/deactivate cameras on the fly. |
| **Settings** | English/اردو with full RTL, shop name, currency, tax, interface mode (auto/desktop/handheld), PIN lock with auto-lock, cloud account, storage use and data reset. |

### Barcode support

* **Phones/tablets:** live camera decoding of every format the engine knows — EAN-8/13,
  UPC-A/E, Code 39/93/128, ITF, Codabar, QR, Data Matrix, PDF417, Aztec and more.
* **Windows:** no live-camera decode (the plugin set has no Windows camera scanner), so the
  app accepts USB/Bluetooth HID scanners that type into the search field, manual entry, and
  barcode **images** decoded offline with ZXing.
* Any code you scan can be assigned to a product; the sell screen matches barcode, serial or name.

### CCTV notes

Clips record until you press stop, limited only by free disk space. Mobile uses the built-in
camera plugin; Windows recording depends on the camera driver through `camera_windows`.
If a device exposes several cameras (USB webcams, front/back), each appears under
*Available cameras* with its own Activate control.

## Run it

```bash
flutter pub get
flutter run -d windows     # or an Android/iOS device
```

Requirements: Flutter 3.50+ / Dart 3.14. Android needs `minSdk 24`; the project is already set.

## Build the native installers

```bash
# Android
flutter build apk --release

# iOS (macOS only; unsigned)
flutter build ios --release --no-codesign

# Windows (Windows only)
flutter build windows --release
```

### GitHub Actions

`.github/workflows/build.yml` builds all three on every push to `main` and on manual runs:

* `ShopOS-android.apk` — release APK (debug-key signed by the Flutter template, ready to sideload)
* `ShopOS-unsigned.ipa` — unsigned IPA for sideloading (AltStore/Sideloadly); App Store needs your certificate
* `ShopOS-Setup.exe` — Inno Setup installer, plus `ShopOS-windows-portable.zip`

Pushing a `v*` tag attaches all artifacts to a GitHub Release.

Launcher icons are generated from `docs/icon-512.png` by `tools/gen_icons.py`, which each
job runs before building (`python3 -m pip install pillow`).

## Supabase (optional cloud)

ShopOS is local-first and works with no account. The cloud adds Google sign-in, a shared chat
room and cross-device sync.

1. Run [`supabase/schema.sql`](supabase/schema.sql) in the SQL editor. It creates the tables,
   shop membership, row-level security, the `shopos-media` bucket and the chat realtime table.
2. Authentication → Providers → **Google**: add your Google OAuth client ID/secret.
3. Authentication → URL configuration: add `io.supabase.shopos://login-callback` as a redirect.
4. Add repository secrets `SUPABASE_URL` and `SUPABASE_ANON_KEY` (Settings → Secrets → Actions).
   CI passes them in with `--dart-define`, so keys never live in the repo.
5. For a local run:

```bash
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

The first signed-in device claims a shop; later devices join the same shop automatically.
Chat attachments upload to the public `shopos-media` bucket when storage policies are in place.

## Local data

Products, receipts, expenses, settings and message metadata live in `shared_preferences`;
photos, voice notes, videos and CCTV clips live as files in the app support directory.
*Settings → Data → Erase shop data* wipes both.

## Design

* Graphite shop floor, brass till accent, mono numerals for money — tokens in `lib/theme.dart`.
* The ShopOS text icon is a drawn brass tile with a ledger "S", paired with an
  Archivo/mono wordmark (`lib/widgets/brand.dart`), and generated into every launcher icon.
* Two deliberate layouts: a desktop rail with a live cart column, and a handheld shell with a
  raised sell button and sheets. Switch manually under *Settings → Interface*.
* Motion: page cross-fades, staggered reveals, animated counts, growing chart bars, a scan-line
  sweep, a receipt that prints out, and a PIN keypad that shakes. Reduced-motion is respected.

## Verified so far

* `flutter analyze` — no errors.
* Launcher icons (Android/iOS/Windows) generated from the ShopOS mark.

Platform binaries are produced by the GitHub Actions workflow — they need Android SDK, Xcode
and the Windows toolchain respectively, so they are not built on the Linux authoring machine.
