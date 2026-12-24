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
