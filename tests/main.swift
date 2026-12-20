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

assert(DisplayTiming.calendarDefault == 5)
assert(DisplayTiming.albumDefault == 5)
assert(DisplayTiming.cameraDefault == 120)
assert(DisplayTiming.slide(0) == 5)
assert(DisplayTiming.camera(800) == 300)
print("Display duration defaults and limits passed")
