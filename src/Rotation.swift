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
