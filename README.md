# Social Recharge

Social Recharge is a quiet, local-first iOS app for remembering the people you genuinely want to spend time with. It keeps the people you have not seen recently near the top, lets you save a small bit of personal context, and records time together without streaks, scores, or pressure.

<p align="center">
  <img src="docs/images/home.png" width="31%" alt="Social Recharge home screen showing people ordered by how long it has been since their last hangout">
  <img src="docs/images/person-detail.png" width="31%" alt="Person detail screen with a quick note, hangout form, and recent history">
  <img src="docs/images/add-person.png" width="31%" alt="Add person sheet with name, relationship, and reminder fields">
</p>

## What it does

- Keeps a short list of friends, family, coworkers, and acquaintances.
- Orders people by the oldest recorded hangout, with people who have no history first.
- Stores a lightweight reminder about each person.
- Logs dated hangouts and shows the six most recent entries on a person's detail screen.
- Supports adding and swipe-deleting people while cleaning up their associated history.
- Adapts its warm editorial interface to light and dark appearance, Dynamic Type, iPhone, and iPad.

## Built with

- SwiftUI
- Combine
- `Codable` models
- `UserDefaults` persistence
- Apple system fonts and SF Symbols

There is no account, backend, analytics SDK, or network dependency. Everything stays on the device in a single encoded `UserDefaults` value.

## Requirements

- macOS with Xcode 26.2 or newer
- iOS 26.2 simulator or device
- An Apple development team only when running on physical hardware

## Run locally

1. Open `Social Recharge POC.xcodeproj` in Xcode.
2. Select the **Social Recharge POC** scheme.
3. Choose an iPhone or iPad running iOS 26.2.
4. Press **Run** (`⌘R`).

For a command-line compile check without code signing:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild \
  -project "Social Recharge POC.xcodeproj" \
  -scheme "Social Recharge POC" \
  -configuration Debug \
  -sdk iphoneos \
  -destination "generic/platform=iOS" \
  CODE_SIGNING_ALLOWED=NO \
  build
```

## Project structure

```text
Social Recharge POC/
├── Social_Recharge_POCApp.swift  # App entry point
├── ContentView.swift             # Home list and add-person flow
├── PersonDetailView.swift        # Notes, logging, and history
├── DesignSystem.swift            # Adaptive colors and shared UI pieces
├── Models.swift                  # Domain models and local persistence
└── Assets.xcassets               # Accent color and app assets
```

## Data and privacy

People and interaction history are encoded locally under the `social_recharge_poc_state` key in `UserDefaults`. The app does not upload, sync, or share this data. Deleting a person also deletes interactions linked to that person.

This proof of concept does not yet include iCloud sync, export, reminders, contact integration, authentication, or encrypted storage. Removing the app or clearing its data removes the saved list.

## Design direction

The interface uses a restrained paper-and-ink palette, serif display type, plain grouped rows, and relationship-specific accents. The goal is to feel like a considered personal notebook while preserving familiar native navigation, controls, accessibility behavior, and platform conventions.
