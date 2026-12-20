# Calendar Photo Display for macOS

A native SwiftUI app that turns a Mac into a family calendar and photo display. By default it alternates between a monthly calendar and a randomly selected photo every 60 seconds. The calendar uses light mode from 7 AM to 5 PM local time and dark mode at other times.

This source snapshot includes the refreshed main window: a dark sidebar, a calendar layout preview with no personal events, and a persistent Start Full Screen button. Full-screen rotation and the existing photo themes are unchanged.

## Build and run

Requires macOS 14 or later and Xcode. This repository contains Swift source and tests, not a prebuilt app, Xcode project, or Makefile. The included Terminal launcher builds a temporary app bundle.

1. In Xcode, create a **macOS App** project using **SwiftUI** and **Swift** or reuse an existing app target. Set the minimum deployment version to macOS 14.
2. Remove the generated app entry point and default view if using a new project. Add all Swift files in `src/` to the app target. Do not add `tests/main.swift` to that target.
3. Add these usage descriptions to the app target's **Info** settings:
   - `NSCalendarsFullAccessUsageDescription`: “Display events from the calendars you select.”
   - `NSPhotoLibraryUsageDescription`: “Display pictures from the Photos album you select.”
   If App Sandbox is enabled, configure the target to allow Calendar and Photos access.
4. Run the app. On **Display**, select **Connect Calendars and Photos** and approve the permissions you want to use. Pick calendars under **Calendars** and an album containing pictures under **Albums**. Use **Settings** to change the interval and photo theme.
5. Select **Start Full Screen**. Press Escape or click the display to return to the setup window.

The app does not edit events or photos. PhotoKit may download originals stored in iCloud. Use a dedicated test calendar and album on any screen other people may see.

## Test

From the repository root on a Mac with Xcode's command-line tools:

```sh
xcrun swiftc src/Rotation.swift tests/main.swift -o /tmp/calendar-photo-display-tests
/tmp/calendar-photo-display-tests
```

For a visual check, temporarily choose a 5-second interval. Verify the setup view lets you select a calendar and an album, then check that full screen alternates calendar → photo → calendar → another photo. Restore your preferred interval afterward.

The main-window refresh was checked for Swift syntax, but has not yet been visually verified on macOS.

## Run from Terminal

With Xcode selected, run `sh scripts/run-local.sh` in the clone. The launcher
builds and signs a local temporary app bundle, then opens it. It does not change
the clone or publish anything. If you use an Xcode app target with App Sandbox
enabled, enable Outgoing Connections for the optional camera feature.

## World Cameras

In **Settings**, turn on **World Cameras**. The buttons underneath preview each
feed without waiting or connecting your personal libraries. During full-screen
playback, one camera appears at the next slide boundary after each 15-minute
mark (up to 45 seconds). **Skip Camera** returns to the regular sequence;
Escape exits full screen. An unavailable feed is skipped. The feature is off
by default and never uses your Mac's camera.

- [Yellowstone National Park](https://www.nps.gov/yell/learn/photosmultimedia/webcams.htm):
  a regularly refreshed National Park Service still image, not video.
- [Shibuya, Tokyo](https://www.youtube.com/watch?v=EH2k3wX-O4w):
  public video from Shibuya Television.
- [Santa Claus Village, Finland](https://www.youtube.com/watch?v=LfY3ThzoXlw):
  public video from the City of Rovaniemi.

Video starts muted. These are third-party, unfiltered feeds; video may include
ads, switch to highlights, or go offline. The app does not upload your photos
or events or store the streams. Preview them before enabling on a family screen.
