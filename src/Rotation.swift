import Foundation

struct Rotation {
    private(set) var photoIndex: Int?
    private var remaining: [Int] = []
    private var previous: Int?
    private var albumCount = 0

    mutating func advance(count: Int) {
        guard photoIndex == nil, count > 0 else {
            photoIndex = nil
            return
        }
        if remaining.isEmpty || albumCount != count {
            albumCount = count
            remaining = Array(0..<count).shuffled()
            if count > 1 && remaining.last == previous {
                remaining.swapAt(count - 1, Int.random(in: 0..<(count - 1)))
            }
        }
        photoIndex = remaining.popLast()
        previous = photoIndex
    }
}

func dayBounds(_ date: Date, calendar: Calendar = .current) -> DateInterval {
    calendar.dateInterval(of: .day, for: date)!
}

func monthDays(_ date: Date, calendar: Calendar = .current) -> [DateInterval] {
    let month = calendar.dateInterval(of: .month, for: date)!
    let first = calendar.dateInterval(of: .weekOfYear, for: month.start)!.start
    var days: [DateInterval] = []
    var cursor = first
    while cursor < month.end || !days.count.isMultiple(of: 7) {
        let day = dayBounds(cursor, calendar: calendar)
        days.append(day)
        cursor = day.end
    }
    return days
}

func occurs(start: Date, end: Date, on day: DateInterval) -> Bool {
    start < day.end && (end > day.start || start >= day.start)
}

func usesLightMode(at date: Date, calendar: Calendar = .autoupdatingCurrent) -> Bool {
    (7..<17).contains(calendar.component(.hour, from: date))
}

/// Wall-clock changes do not affect this interval. Resume without replaying missed breaks.
struct CameraSchedule {
    let intervalSeconds: Int64
    private var nextDue: Duration
    private var cursor = 0

    init(intervalSeconds: Int64 = 15 * 60) {
        precondition(intervalSeconds > 0)
        self.intervalSeconds = intervalSeconds
        nextDue = .seconds(intervalSeconds)
    }

    mutating func take(at elapsed: Duration, count: Int) -> Int? {
        guard count > 0, elapsed >= nextDue else { return nil }
        let seconds = elapsed.components.seconds
        nextDue = .seconds(seconds - seconds % intervalSeconds + intervalSeconds)
        let index = cursor % count
        cursor = (index + 1) % count
        return index
    }
}

func chooseAlbumID(
    savedID: String,
    albums: [(id: String, title: String?)]
) -> String? {
    if albums.contains(where: { $0.id == savedID }) { return savedID }
    return albums.first {
        $0.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            .caseInsensitiveCompare("MagicMirror") == .orderedSame
    }?.id
}

enum DisplayTiming {
    static let calendarDefault = 30
    static let albumDefault = 30
    static let cameraDefault = 120
    static let slideRange = 5...3600
    static let cameraRange = 15...300

    static func slide(_ value: Int) -> Int {
        min(slideRange.upperBound, max(slideRange.lowerBound, value))
    }

    static func camera(_ value: Int) -> Int {
        min(cameraRange.upperBound, max(cameraRange.lowerBound, value))
    }
}

/// Unlike a photo interval, a video has no fixed maximum playback time.
/// Only a natural end, a failure or 30 seconds without progress ends the turn.
struct VideoPlaybackWatchdog {
    private var furthestPosition: Double = 0
    private var lastProgress: Duration = .zero
    static let stallLimit: Duration = .seconds(30)

    mutating func shouldContinue(
        positionSeconds: Double, elapsed: Duration, ended: Bool, failed: Bool
    ) -> Bool {
        guard !ended, !failed else { return false }
        if positionSeconds.isFinite, positionSeconds > furthestPosition {
            furthestPosition = positionSeconds
            lastProgress = elapsed
        }
        return elapsed - lastProgress < Self.stallLimit
    }
}

/// Eleven ordered learning cards: alphabet, then ten consecutive number groups.
struct LearningSlide: Equatable {
    let title: String
    let symbols: [String]

    static let all: [LearningSlide] = [
        LearningSlide(title: "A – Z", symbols: "ABCDEFGHIJKLMNOPQRSTUVWXYZ".map(String.init))
    ] + (0..<10).map { group in
        let first = group * 10 + 1
        return LearningSlide(
            title: "\(first) – \(first + 9)",
            symbols: (first...(first + 9)).map(String.init)
        )
    }

    var isAlphabet: Bool { symbols.count == 26 }

    func columns(landscape: Bool) -> Int {
        isAlphabet ? (landscape ? 7 : 4) : (landscape ? 5 : 2)
    }
}

/// Show one learning card, then allow a fresh gap for the regular display.
/// A delayed slide never causes a backlog of consecutive learning cards.
struct LearningSchedule {
    static let durationSeconds = 5 * 60
    static let defaultGapMinutes = 5
    static let gapRange = 1...60
    private var nextDue: Duration
    private var cursor = 0
    private let gap: Duration

    init(gapMinutes: Int = LearningSchedule.defaultGapMinutes) {
        let minutes = min(Self.gapRange.upperBound, max(Self.gapRange.lowerBound, gapMinutes))
        gap = .seconds(minutes * 60)
        nextDue = gap
    }

    mutating func take(at elapsed: Duration) -> LearningSlide? {
        guard elapsed >= nextDue else { return nil }
        let slide = LearningSlide.all[cursor]
        cursor = (cursor + 1) % LearningSlide.all.count
        nextDue = elapsed + .seconds(Self.durationSeconds) + gap
        return slide
    }
}

/// Daily display hours use the Mac's current local wall clock, not a 24-hour timer.
/// The end is exclusive; a window can cross midnight. Equal times mean all day.
struct DailyDisplaySchedule {
    static let defaultWake = 6 * 60
    static let defaultSleep = 21 * 60
    let wakeMinute: Int
    let sleepMinute: Int
    let enabled: Bool

    init(enabled: Bool = true, wakeMinute: Int = DailyDisplaySchedule.defaultWake, sleepMinute: Int = DailyDisplaySchedule.defaultSleep) {
        self.enabled = enabled
        self.wakeMinute = (0..<1440).contains(wakeMinute) ? wakeMinute : Self.defaultWake
        self.sleepMinute = (0..<1440).contains(sleepMinute) ? sleepMinute : Self.defaultSleep
    }

    func isAwake(at date: Date, calendar: Calendar = .autoupdatingCurrent) -> Bool {
        guard enabled, wakeMinute != sleepMinute else { return true }
        let minute = calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
        if wakeMinute < sleepMinute {
            return wakeMinute <= minute && minute < sleepMinute
        }
        return minute >= wakeMinute || minute < sleepMinute
    }
}
