# Magic Mirror — Calendar & Photo Display for macOS

A native SwiftUI app that transforms your Mac into a family calendar, photo and video display, learning board, and window to the world.

## Features at a glance

| Feature | Default behavior |
| --- | --- |
| Automatic display schedule | Daily 6 AM–9 PM, adjustable; pauses content overnight |
| Monthly calendar | 30 seconds; light appearance 7 AM–5 PM, dark otherwise |
| Family photos | 30 seconds each; shuffled album, optional random kids' background themes |
| Family videos | Play to the end; muted by default |
| Kids' Learning | 11 high-contrast white boards (A–Z and groups of ten through 100), five minutes per board, with a five-minute gap |
| World Cameras | Optional 16 public feeds; a two-minute break after each 15-minute mark, at a slide boundary |

SwiftUI, PhotoKit, EventKit, AVFoundation, and WebKit run natively on macOS 14+. The app does not upload photos, videos, or calendar events. The camera feature connects only to public third-party sources.

- [Quick start](#quick-start)
- [Build and run in Xcode](#build-and-run)
- [Tests](#test)
- [Automatic daily display sleep and wake](#automatic-daily-display-sleep-and-wake)
- [Kids' Learning](#kids-learning)
- [World camera gallery — all 16 feeds](#world-cameras)
- [Photos and videos](#photos-and-videos)

## Quick start

Install Xcode and select its command-line tools. Then open Terminal on the Mac which will run the display:

```sh
mkdir -p ~/Projects
cd ~/Projects
git clone https://github.com/bhuppal/macos-magic-mirror-home-util-apps-display.git
cd macos-magic-mirror-home-util-apps-display
sh scripts/run-local.sh
```

The app builds and opens. Select **Connect Calendars and Photos**, choose your calendar and the `MagicMirror` album (or another album), then select **Start Full Screen**. Grant the requested Calendar and Photos permissions; the app uses them only to read selected data. In **Settings**, configure the optional public cameras and learning boards. Press Escape to leave full screen.

After cloning once, quit the running app and use this single command from any Terminal location to update and launch:

```sh
(cd ~/Projects/macos-magic-mirror-home-util-apps-display && git pull --ff-only origin main && sh scripts/run-local.sh)
```

To launch without pulling, omit `git pull --ff-only origin main &&`.

## Build and run

Requires macOS 14 or later and Xcode. This repository contains Swift source and tests, not a prebuilt app, Xcode project, or Makefile. The included Terminal launcher builds a temporary app bundle.

1. In Xcode, create a **macOS App** project using **SwiftUI** and **Swift** or reuse an existing app target. Set the minimum deployment version to macOS 14.
2. Remove the generated app entry point and default view if using a new project. Add all Swift files in `src/` to the app target. Do not add `tests/main.swift` to that target.
3. Add these usage descriptions to the app target's **Info** settings:
   - `NSCalendarsFullAccessUsageDescription`: “Display events from the calendars you select.”
   - `NSPhotoLibraryUsageDescription`: “Display photos and videos from the Photos album you select.”
   If App Sandbox is enabled, configure the target to allow Calendar and Photos access.
4. Run the app and select **Connect Calendars and Photos**. Pick at least one calendar and an album with photos or videos. If no valid album selection is already saved, the app picks **MagicMirror** when it exists in Photos. You can change the album at any time in setup.
5. Select **Start Full Screen**. Press Escape or click the display to return to the setup window.

The app does not edit events, photos, or videos. PhotoKit may download originals stored in iCloud. Use a dedicated test calendar and album on any screen other people may see.

## Test

From the repository root on a Mac with Xcode's command-line tools:

```sh
xcrun swiftc src/Rotation.swift tests/main.swift -o /tmp/calendar-photo-display-tests
/tmp/calendar-photo-display-tests
```

For a visual check, verify the setup view lets you select a calendar and an album, then start full screen. The default sequence is calendar (30 seconds) → photo (30 seconds) or video (full duration) → calendar (30 seconds) → next shuffled item. With public cameras enabled, a camera interrupts at a slide boundary after each 15-minute mark, then the regular sequence resumes.

The recent changes have been checked for Swift syntax and camera source availability. The native build, playback, slideshow transitions and full-screen learning board layout still need verification on macOS. Run the test command above on your Mac; the tests cover rotation, calendar calculations, timings, learning cards and camera scheduling.

## Run from Terminal

With Xcode selected, run `sh scripts/run-local.sh` in the clone. To get the latest version first, run `git pull --ff-only origin main`. The launcher
builds and signs a local temporary app bundle, then opens it. It does not change
the clone or publish anything. If you use an Xcode app target with App Sandbox
enabled, enable Outgoing Connections for the optional camera feature.

## Automatic daily display sleep and wake

In **Settings → Daily Display Schedule**, leave automatic sleep/wake enabled (default).
The local-clock defaults are **6:00 AM wake and 9:00 PM sleep**, every day. Either
hour and minute can be changed; the same wake and sleep time means always active.
Select **Start Full Screen** once, then leave the app running on your dedicated,
plugged-in Mac. The schedule is separate from calendar light/dark mode.

- At the sleep time, the app cancels the slideshow, media audio and camera view,
  switches to black, releases the display idle-sleep assertion, and requests actual
  macOS display sleep using `pmset displaysleepnow`. The Mac itself stays awake on
  a temporary idle-system-sleep assertion, so its clock can continue running.
- At wake time the app requests display wake via `caffeinate -u -t 5`, holds the
  display awake during active hours, and starts the slideshow anew with current
  calendar events and a refreshed album snapshot. A video playing at the sleep
  deadline is stopped; within display hours videos still play to completion.
- The schedule uses current local wall-clock time, including DST and time zone
  changes. Allow about a second for the application to notice a boundary. If you
  deliberately wake the display overnight, it remains black until morning or
  you press Escape/click to stop; the app does not fight manual activity.
- **All connected displays** are affected by the sleep request, not just the
  Magic Mirror window. Turn off the schedule if using another monitor for work.
  Press Escape or click to exit and release temporary power assertions. The
  setting does not create system-wide schedules, change energy preferences,
  launch at login, or change screen-lock/security settings.
- **Unattended wake requires the Mac and its logged-in session to remain awake.**
  Keep a laptop lid open and connect AC power. Manual system sleep, a closed lid,
  low battery, shutdown, restart, or an external screen's independent power
  controls can prevent unattended operation. The app cannot unlock macOS;
  when a password is required after display sleep, the lock screen may appear
  instead of the slideshow. Do not weaken security on a shared/work Mac.
  See [Apple's Lock Screen settings](https://support.apple.com/guide/mac-help/mh11784/mac).
  If display sleep is denied, the app still stops content and shows black.

**Quick on-Mac test:** set sleep time 2 minutes ahead and wake time 4 minutes
 ahead, keep the other settings unchanged, start full screen and observe both
 transitions without keyboard/mouse input. Then press Escape and restore the
 6 AM–9 PM defaults. The screen should power off in between; the slideshow
 should restart when the display wakes if the session remains unlocked. If
 it does not, inspect `pmset -g assertions` while the app runs, check whether
 macOS locked the session, and check Console for `DailySchedule` messages.
 Do not use `sudo pmset` or edit global schedules to test this feature.
 The physical sleep/wake behavior has to be verified on the target Mac;
 the automated tests cover the schedule calculation, not display hardware.

## Kids' Learning

Learning boards are enabled by default. After five minutes of regular playback,
the next slide boundary shows one large white board with bold black letters and numbers for **five minutes**:

- A–Z, all 26 uppercase letters visible at once.
- 1–10, 11–20, 21–30, 31–40, 41–50, 51–60, 61–70, 71–80, 81–90, 91–100.

### Learning board previews

These original layout mockups illustrate the white-background, bold black design. They represent the intended full-screen layout; they are not captures from a running macOS app.

**Alphabet (A–Z)**

![Alphabet learning board with A through Z in large black letters on a white background](docs/previews/kids-alphabet.png)

**Counting (1–10)**

![Counting learning board with numbers one through ten in large black type on a white background](docs/previews/kids-counting.png)

The ten counting boards follow the same layout through 91–100.

The boards cycle in this order and repeat. The grid scales to the screen, with
fewer columns on a narrow display. After each board, the calendar and shuffled
album resume for another five minutes by default. Under **Settings → Kids'
Learning**, turn the feature off, adjust the time between boards (1–60 minutes),
or preview any board immediately. A playing video finishes before a learning
board begins. A camera due at a slide boundary goes first; cameras never cut
short a learning board. Escape or click exits full screen as usual.

For a visual check, preview A–Z and 91–100 and confirm every character fits.
Set the gap to one minute to test the first automatic learning board, wait
five minutes for regular playback to resume, and check the next board appears
in order. Test Escape while a board is displayed.

## World Cameras

In **Settings → World Cameras**, turn on **Show public cameras**. The buttons underneath preview each
feed without waiting or connecting your personal libraries. During full-screen
playback, one of the 16 cameras appears at the next slide boundary after each 15-minute
mark (2 minutes after the feed loads, by default). If a video is playing when a camera is due, the camera waits until that video finishes. You can adjust the calendar, photo, and camera durations in Settings. **Skip Camera** returns to the regular sequence;
Escape exits full screen. An unavailable feed is skipped. The feature is off
by default and never uses your Mac's camera.

### Camera preview gallery

Each image is linked to its public provider page. **Webcam/satellite images** (7) are linked directly to the provider's latest available still; **video previews** (9) are the publisher's YouTube thumbnails, not screenshots of the current live video. Images are hosted by the original providers, may be cached by GitHub, and can be dark, stale, or unavailable. Click a preview to open the actual source. No camera recordings or third-party images are bundled in this repository.

| Preview | Camera and description |
| --- | --- |
| <a href="https://www.nps.gov/yell/learn/photosmultimedia/webcams.htm"><img src="https://www.nps.gov/webcams-yell/mammoth_parade.jpg" alt="Yellowstone National Park, USA — Webcam image" width="360"></a> | **01. [Yellowstone National Park, USA](https://www.nps.gov/yell/learn/photosmultimedia/webcams.htm)** <br> Mammoth Hot Springs and surrounding mountains; refreshed still image. <br> **Webcam image** · National Park Service |
| <a href="https://www.youtube.com/watch?v=EH2k3wX-O4w"><img src="https://i.ytimg.com/vi/EH2k3wX-O4w/maxresdefault.jpg" alt="Shibuya, Tokyo, Japan — Video preview" width="360"></a> | **02. [Shibuya, Tokyo, Japan](https://www.youtube.com/watch?v=EH2k3wX-O4w)** <br> Street scenes and city activity in Shibuya. <br> **Video preview** · Shibuya Television |
| <a href="https://www.youtube.com/watch?v=LfY3ThzoXlw"><img src="https://i.ytimg.com/vi/LfY3ThzoXlw/maxresdefault.jpg" alt="Santa Claus Village, Finland — Video preview" width="360"></a> | **03. [Santa Claus Village, Finland](https://www.youtube.com/watch?v=LfY3ThzoXlw)** <br> The Arctic Circle village, festive lights and seasonal snow. <br> **Video preview** · City of Rovaniemi |
| <a href="https://www.wilhelma.de/aktuelles/webcam"><img src="https://www.wilhelma.de/fileadmin/webcam/webcam02.jpg" alt="Wilhelma Botanical Garden, Germany — Webcam image" width="360"></a> | **04. [Wilhelma Botanical Garden, Germany](https://www.wilhelma.de/aktuelles/webcam)** <br> Magnolias, water lilies and the historic glasshouses. <br> **Webcam image** · Wilhelma |
| <a href="https://www.allaboutbirds.org/cams/panama-hummingbird-feeders/"><img src="https://i.ytimg.com/vi/0xFARCdZ3vA/maxresdefault.jpg" alt="Tropical Hummingbirds, Panama — Video preview" width="360"></a> | **05. [Tropical Hummingbirds, Panama](https://www.allaboutbirds.org/cams/panama-hummingbird-feeders/)** <br> Hummingbirds visiting feeders in tropical rainforest surroundings. <br> **Video preview** · Cornell Lab Bird Cams / Canopy Tower |
| <a href="https://www.blueba.de/en/webcam.html"><img src="https://www.blueba.de/Aktuell/livepic.jpg" alt="Blooming Baroque Gardens, Germany — Webcam image" width="360"></a> | **06. [Blooming Baroque Gardens, Germany](https://www.blueba.de/en/webcam.html)** <br> Formal gardens at Ludwigsburg Palace; lighting and flowers change with the season. <br> **Webcam image** · Blühendes Barock |
| <a href="https://www.allaboutbirds.org/cams/cornell-lab-feederwatch/"><img src="https://i.ytimg.com/vi/x10vL6_47Dw/maxresdefault.jpg" alt="Cornell Bird Feeding Garden, USA — Video preview" width="360"></a> | **07. [Cornell Bird Feeding Garden, USA](https://www.allaboutbirds.org/cams/cornell-lab-feederwatch/)** <br> Birds feeding near Sapsucker Woods, New York. <br> **Video preview** · Cornell Lab Bird Cams |
| <a href="https://www.nps.gov/media/webcam/view.htm?id=7553A227-AAEA-6A87-2496155B0FB5BE97"><img src="https://www.nps.gov/webcams-redw/Elk_Prairie.jpg" alt="Elk Prairie, Redwood Parks, USA — Webcam image" width="360"></a> | **08. [Elk Prairie, Redwood Parks, USA](https://www.nps.gov/media/webcam/view.htm?id=7553A227-AAEA-6A87-2496155B0FB5BE97)** <br> An open meadow backed by redwood forest; elk may appear. <br> **Webcam image** · National Park Service |
| <a href="https://www.alnwickgarden.com/2026/09/24/climate-action-hub-installs-wildlife-cameras/"><img src="https://i.ytimg.com/vi/UUh2v4ZEd8g/maxresdefault.jpg" alt="Alnwick Garden Woodland, England — Video preview" width="360"></a> | **09. [Alnwick Garden Woodland, England](https://www.alnwickgarden.com/2026/09/24/climate-action-hub-installs-wildlife-cameras/)** <br> A woodland floor and trees viewed by the Climate Action Hub wildlife camera. <br> **Video preview** · The Alnwick Garden |
| <a href="https://www.nps.gov/media/webcam/view.htm?id=81B4690A-1DD8-B71B-0B2D069E1CB02E6A"><img src="https://www.nps.gov/webcams-glac/LakeMcDonald1.jpg" alt="Lake McDonald, Glacier National Park, USA — Webcam image" width="360"></a> | **10. [Lake McDonald, Glacier National Park, USA](https://www.nps.gov/media/webcam/view.htm?id=81B4690A-1DD8-B71B-0B2D069E1CB02E6A)** <br> A mountain lake, forested shoreline and seasonal scenery. <br> **Webcam image** · National Park Service |
| <a href="https://eol.jsc.nasa.gov/ESRS/HDEV/"><img src="https://i.ytimg.com/vi/ROboUHfPUrU/maxresdefault.jpg" alt="Earth from the International Space Station — Video preview" width="360"></a> | **11. [Earth from the International Space Station](https://eol.jsc.nasa.gov/ESRS/HDEV/)** <br> Official external HD views from orbit; occasional darkness or loss of signal is normal. <br> **Video preview** · NASA |
| <a href="https://www.youtube.com/watch?v=gIv9J38Dax8"><img src="https://i.ytimg.com/vi/gIv9J38Dax8/maxresdefault.jpg" alt="Niagara Falls, Canada / USA — Video preview" width="360"></a> | **12. [Niagara Falls, Canada / USA](https://www.youtube.com/watch?v=gIv9J38Dax8)** <br> Horseshoe Falls, mist, river and changing light. <br> **Video preview** · EarthCam / Fallsview Casino Resort |
| <a href="https://www.youtube.com/watch?v=z_Dn0wGfGSU"><img src="https://i.ytimg.com/vi/z_Dn0wGfGSU/maxresdefault.jpg" alt="Waikiki Beach, Hawaii, USA — Video preview" width="360"></a> | **13. [Waikiki Beach, Hawaii, USA](https://www.youtube.com/watch?v=z_Dn0wGfGSU)** <br> Honolulu’s shoreline and turquoise Pacific waters. <br> **Video preview** · EarthCam / Hilton Waikiki Beach |
| <a href="https://www.star.nesdis.noaa.gov/GOES/fulldisk.php?sat=G19"><img src="https://cdn.star.nesdis.noaa.gov/GOES19/ABI/FD/GEOCOLOR/1808x1808.jpg" alt="Planet Earth from GOES-19 — Satellite image" width="360"></a> | **14. [Planet Earth from GOES-19](https://www.star.nesdis.noaa.gov/GOES/fulldisk.php?sat=G19)** <br> Full-disk GeoColor Earth imagery, typically updated about every 10 minutes; multispectral infrared at night. Educational, not a weather forecast. <br> **Satellite image** · NOAA NESDIS / STAR and CIRA/RAMMB |
| <a href="https://rhyfall-maendli.ch/en/travel-planning/livecam/"><img src="https://i.ytimg.com/vi/h7RChRwe2mM/maxresdefault.jpg" alt="Rhine Falls, Switzerland — Video preview" width="360"></a> | **15. [Rhine Falls, Switzerland](https://rhyfall-maendli.ch/en/travel-planning/livecam/)** <br> A broad waterfall and historic scenery along the Rhine. <br> **Video preview** · Schaffhauserland Tourismus / Rhine Falls Boat Tours |
| <a href="https://www.nps.gov/media/webcam/view.htm?id=81B467E2-1DD8-B71B-0B91DCA0B089397B"><img src="https://www.nps.gov/webcams-pais/camera.jpg" alt="Malaquite Beach, Padre Island, Texas, USA — Webcam image" width="360"></a> | **16. [Malaquite Beach, Padre Island, Texas, USA](https://www.nps.gov/media/webcam/view.htm?id=81B467E2-1DD8-B71B-0B91DCA0B089397B)** <br> Sandy shore, dunes and Gulf waters; provider refreshes approximately every minute. <br> **Webcam image** · National Park Service |

Cameras rotate in order; they can be dark at night, and daytime-only snapshots may show the last available image.
Video starts muted. These are third-party, unfiltered feeds; video may include
ads, switch to highlights, or go offline. The app does not upload your photos
or events or store the streams. Preview them before enabling on a family screen.

## Photos and videos

Use an ordinary Photos album named `MagicMirror` or select another album in
**Family album**. The app snapshots the selected album when you start full
screen; stop and restart to include new additions from Photos. It alternates
between calendar and media, visits every available photo and video once per
shuffled round, then keeps looping. With multiple items, the last item in one
round won't immediately repeat at the start of the next.

Video plays automatically and starts muted unless you turn off **Mute album
videos** in Settings. The adjustable photo interval (30 seconds by default)
does not limit video playback. Existing saved intervals are preserved; select
**Settings → Photos and videos → Use 30-second defaults** to reset both.
Videos play until their natural end and
then advance. If a video fails or makes no playback progress for 30 seconds,
it is skipped so the slideshow can continue. Items that fail to load are
also skipped for that round. No photos, clips, or calendar entries are uploaded
by the app.

To check the behavior, use a test album with two photos, a short video
(under 30 seconds), and a longer video (over 30 seconds). Start the display
and check every item appears before repeats, each photo gets the configured
duration, each video plays to its end, the calendar returns when a clip
finishes, and Escape stops playback immediately.
