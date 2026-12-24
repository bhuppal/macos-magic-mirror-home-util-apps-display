# Calendar Photo Display for macOS

A native SwiftUI app that turns a Mac into a family calendar and photo display. By default it alternates between a monthly calendar for 30 seconds and the next item from a shuffled album (30 seconds for photos, full duration for videos). Photos and videos share one shuffle. The calendar uses light mode from 7 AM to 5 PM local time and dark mode at other times.

The main window puts your album, calendars, preview, and Start Full Screen in one place and follows your Mac’s appearance. The monthly calendar display retains its local-time light and dark schedule.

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

The main-window refresh was checked for Swift syntax, but has not yet been visually verified on macOS.

## Run from Terminal

With Xcode selected, run `sh scripts/run-local.sh` in the clone. To get the latest version first, run `git pull --ff-only origin main`. The launcher
builds and signs a local temporary app bundle, then opens it. It does not change
the clone or publish anything. If you use an Xcode app target with App Sandbox
enabled, enable Outgoing Connections for the optional camera feature.

## Kids' Learning

Learning boards are enabled by default. After five minutes of regular playback,
the next slide boundary shows one large white board with bold black letters and numbers for **five minutes**:

- A–Z, all 26 uppercase letters visible at once.
- 1–10, 11–20, 21–30, 31–40, 41–50, 51–60, 61–70, 71–80, 81–90, 91–100.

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

- [Yellowstone National Park](https://www.nps.gov/yell/learn/photosmultimedia/webcams.htm):
  a regularly refreshed National Park Service still image, not video.
- [Shibuya, Tokyo](https://www.youtube.com/watch?v=EH2k3wX-O4w):
  public video from Shibuya Television.
- [Santa Claus Village, Finland](https://www.youtube.com/watch?v=LfY3ThzoXlw):
  public video from the City of Rovaniemi.

Seven nature and garden cameras:

- [Wilhelma Botanical Garden, Germany](https://www.wilhelma.de/aktuelles/webcam):
  magnolia grove, water lilies, and historic glasshouses; refreshed still image.
- [Tropical Hummingbirds, Panama](https://www.allaboutbirds.org/cams/panama-hummingbird-feeders/):
  hummingbird feeders at a tropical rainforest lodge; public video.
- [Blooming Baroque Gardens, Germany](https://www.blueba.de/en/webcam.html):
  ornamental gardens; provider refreshes the image from 7 AM to 9 PM local time.
- [Cornell Bird Feeding Garden, USA](https://www.allaboutbirds.org/cams/cornell-lab-feederwatch/):
  bird feeding garden beside Sapsucker Woods; public video.
- [Elk Prairie, Redwood National and State Parks, USA](https://www.nps.gov/media/webcam/view.htm?id=7553A227-AAEA-6A87-2496155B0FB5BE97):
  grassland and redwood forest, with possible elk sightings; refreshed still image.
- [Alnwick Garden Woodland, England](https://www.alnwickgarden.com/2026/09/24/climate-action-hub-installs-wildlife-cameras/):
  woodland wildlife camera from the garden's Climate Action Hub; public video.
- [Lake McDonald, Glacier National Park, USA](https://www.nps.gov/media/webcam/view.htm?id=81B4690A-1DD8-B71B-0B2D069E1CB02E6A):
  mountains, lakeshore and seasonal forests; refreshed still image.

Six more public feeds for space, waterfalls, and beaches (16 feeds total):

- [Earth from the International Space Station](https://eol.jsc.nasa.gov/ESRS/HDEV/):
  NASA's official external HD camera; public video. Earth can be dark during orbital nighttime, and signals may be interrupted.
- [Niagara Falls, Canada / USA](https://www.youtube.com/watch?v=gIv9J38Dax8):
  EarthCam's view of Horseshoe Falls; public video.
- [Waikiki Beach, Hawaii, USA](https://www.youtube.com/watch?v=z_Dn0wGfGSU):
  EarthCam's view from Honolulu; public video.
- [Planet Earth from GOES-19](https://www.star.nesdis.noaa.gov/GOES/fulldisk.php?sat=G19):
  NOAA's full-disk GeoColor satellite image, usually updated every 10 minutes;
  visible color by day and multispectral infrared imagery at night. Educational
  imagery, not a live motion camera or operational weather forecast.
- [Rhine Falls, Switzerland](https://rhyfall-maendli.ch/en/travel-planning/livecam/):
  Schaffhauserland Tourismus's waterfall view linked by Rhine Falls Boat Tours; public video.
- [Malaquite Beach, Padre Island, Texas, USA](https://www.nps.gov/media/webcam/view.htm?id=81B467E2-1DD8-B71B-0B91DCA0B089397B):
  a National Park Service webcam of the shore, refreshed about once a minute.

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
