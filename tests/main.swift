import Foundation

var rotation = Rotation()
assert(rotation.photoIndex == nil)
var previous: Int?
for count in [5, 5, 5, 2, 2, 1, 1, 7] {
    var seen = Set<Int>()
    for _ in 0..<count {
        rotation.advance(count: count)
        let index = rotation.photoIndex!
        assert(count == 1 || index != previous)
        previous = index
        seen.insert(index)
        rotation.advance(count: count)
        assert(rotation.photoIndex == nil)
    }
    assert(seen == Set(0..<count))
}
rotation.advance(count: 0)
assert(rotation.photoIndex == nil)
var calendar = Calendar(identifier: .gregorian)
calendar.timeZone = TimeZone(identifier: "America/New_York")!
let date = calendar.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 12))!
let day = dayBounds(date, calendar: calendar)
assert(day.duration == 23 * 3600)
assert(dayBounds(day.end, calendar: calendar).start == day.end)
calendar.firstWeekday = 1
let march = monthDays(date, calendar: calendar)
assert(march.count == 35 && march[7] == day)
calendar.firstWeekday = 2
let mondayGrid = monthDays(date, calendar: calendar)
assert(mondayGrid.count == 42 && mondayGrid[13] == day)
assert(calendar.component(.weekday, from: mondayGrid[0].start) == 2)
assert(occurs(start: day.start, end: day.end, on: day))
assert(occurs(start: day.start - 100, end: date, on: day))
assert(!occurs(start: date, end: day.end, on: march[8]))
assert(!occurs(start: day.end, end: day.end + 60, on: day))
assert(occurs(start: day.start, end: day.start, on: day))
for (hour, minute, expected) in [
    (0, 0, false), (6, 59, false), (7, 0, true), (16, 59, true), (17, 0, false), (23, 59, false),
] {
    let localTime = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: date)!
    assert(usesLightMode(at: localTime, calendar: calendar) == expected)
}
print("Rotation, month grid and appearance checks passed")

var cameras = CameraSchedule()
assert(cameras.take(at: .seconds(899), count: 3) == nil)
assert(cameras.take(at: .seconds(900), count: 3) == 0)
assert(cameras.take(at: .seconds(900), count: 3) == nil)
assert(cameras.take(at: .seconds(1801), count: 3) == 1)
assert(cameras.take(at: .seconds(3600), count: 3) == 2)
assert(cameras.take(at: .seconds(3600), count: 3) == nil)
assert(cameras.take(at: .seconds(4500), count: 0) == nil)
assert(cameras.take(at: .seconds(4500), count: 3) == 0)
// The expanded sixteen-camera lineup advances once per due break and wraps.
var expandedCameras = CameraSchedule()
for index in 0..<32 {
    let elapsed = Duration.seconds((index + 1) * 900)
    assert(expandedCameras.take(at: elapsed, count: 16) == index % 16)
    assert(expandedCameras.take(at: elapsed, count: 16) == nil)
}
print("Camera scheduling and wraparound checks passed")

let familyAlbums: [(id: String, title: String?)] = [
    ("trips", "Trips"), ("mirror", " MagicMirror "), ("unnamed", nil)
]
assert(chooseAlbumID(savedID: "", albums: familyAlbums) == "mirror")
assert(chooseAlbumID(savedID: "trips", albums: familyAlbums) == "trips")
assert(chooseAlbumID(savedID: "removed", albums: familyAlbums) == "mirror")
assert(chooseAlbumID(savedID: "", albums: [("upper", "MAGICMIRROR")]) == "upper")
assert(chooseAlbumID(savedID: "", albums: [("other", "MagicMirror Backup")]) == nil)
assert(chooseAlbumID(savedID: "", albums: []) == nil)
print("Default album and saved-choice checks passed")

assert(DisplayTiming.calendarDefault == 30)
assert(DisplayTiming.albumDefault == 30)
assert(DisplayTiming.cameraDefault == 120)
assert(DisplayTiming.slide(0) == 5)
assert(DisplayTiming.camera(800) == 300)
print("Display duration defaults and limits passed")

// Videos are not constrained by the photo timer, including multi-minute clips.
var playingVideo = VideoPlaybackWatchdog()
for second in 0...1800 {
    assert(playingVideo.shouldContinue(
        positionSeconds: Double(second), elapsed: .seconds(second), ended: false, failed: false))
}
assert(!playingVideo.shouldContinue(
    positionSeconds: 1800, elapsed: .seconds(1800), ended: true, failed: false))

// A short clip advances immediately on completion, even before the photo interval.
var shortVideo = VideoPlaybackWatchdog()
assert(shortVideo.shouldContinue(
    positionSeconds: 1, elapsed: .seconds(1), ended: false, failed: false))
assert(!shortVideo.shouldContinue(
    positionSeconds: 2, elapsed: .seconds(2), ended: true, failed: false))

// Progress resets the stall budget; invalid times do not count as progress.
var stalledVideo = VideoPlaybackWatchdog()
assert(stalledVideo.shouldContinue(
    positionSeconds: 0, elapsed: .seconds(29), ended: false, failed: false))
assert(stalledVideo.shouldContinue(
    positionSeconds: 10, elapsed: .seconds(30), ended: false, failed: false))
assert(stalledVideo.shouldContinue(
    positionSeconds: .nan, elapsed: .seconds(59), ended: false, failed: false))
assert(!stalledVideo.shouldContinue(
    positionSeconds: 10, elapsed: .seconds(60), ended: false, failed: false))
var failedVideo = VideoPlaybackWatchdog()
assert(!failedVideo.shouldContinue(
    positionSeconds: 0, elapsed: .zero, ended: false, failed: true))
print("Full video playback, completion, and stalled/failed video checks passed")

// Learning cards cover every uppercase letter and the integers 1...100 once.
let learningCards = LearningSlide.all
assert(learningCards.count == 11)
assert(learningCards[0].symbols == "ABCDEFGHIJKLMNOPQRSTUVWXYZ".map(String.init))
assert(learningCards.dropFirst().allSatisfy { $0.symbols.count == 10 })
assert(learningCards.dropFirst().flatMap { $0.symbols } == (1...100).map(String.init))
assert(learningCards[0].columns(landscape: true) == 7)
assert(learningCards[0].columns(landscape: false) == 4)
assert(learningCards[10].columns(landscape: true) == 5)
assert(learningCards[10].columns(landscape: false) == 2)
assert(LearningSchedule.durationSeconds == 300)
var learning = LearningSchedule()
assert(learning.take(at: .seconds(299)) == nil)
for index in 0..<22 {
    let due = Duration.seconds(300 + index * 600)
    assert(learning.take(at: due) == learningCards[index % 11])
    assert(learning.take(at: due + .seconds(599)) == nil)
}
var delayedLearning = LearningSchedule(gapMinutes: 2)
assert(delayedLearning.take(at: .seconds(119)) == nil)
assert(delayedLearning.take(at: .seconds(1300)) == learningCards[0])
assert(delayedLearning.take(at: .seconds(1719)) == nil)
assert(delayedLearning.take(at: .seconds(1720)) == learningCards[1])
print("Alphabet, counting groups, responsive columns, five-minute duration and wraparound checks passed")

// Daily display scheduling is independent of appearance and uses local wall-clock time.
let daily = DailyDisplaySchedule()
for (hour, minute, expected) in [
    (0, 0, false), (5, 59, false), (6, 0, true), (20, 59, true), (21, 0, false), (23, 59, false),
] {
    for day in [date, calendar.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 12))!] {
        let local = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)!
        assert(daily.isAwake(at: local, calendar: calendar) == expected)
        assert(DailyDisplaySchedule(enabled: false).isAwake(at: local, calendar: calendar))
    }
}
let evening = DailyDisplaySchedule(wakeMinute: 21 * 60, sleepMinute: 6 * 60)
for (hour, expected) in [(0, true), (5, true), (6, false), (20, false), (21, true)] {
    let local = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: date)!
    assert(evening.isAwake(at: local, calendar: calendar) == expected)
    assert(DailyDisplaySchedule(wakeMinute: 360, sleepMinute: 360).isAwake(at: local, calendar: calendar))
}
assert(DailyDisplaySchedule(wakeMinute: -1, sleepMinute: 1440).wakeMinute == 360)
assert(DailyDisplaySchedule(wakeMinute: -1, sleepMinute: 1440).sleepMinute == 1260)
print("Daily schedule boundaries, overnight windows, DST days, and disable checks passed")
