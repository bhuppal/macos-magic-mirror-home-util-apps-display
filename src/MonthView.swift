import EventKit
import SwiftUI

struct MonthView: View {
    let today: Date
    let events: [EKEvent]
    let page: Int
    private let calendar = Calendar.current

    var body: some View {
        let days = monthDays(today, calendar: calendar)
        let weeks = days.count / 7
        GeometryReader { geo in
            let scale = min(1.8, min(geo.size.width / 1280, geo.size.height / 800))
            let height = (geo.size.height - 108 * scale) / CGFloat(weeks)
            VStack(spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    Text(today.formatted(.dateTime.month(.wide))).bold()
                    Text(today.formatted(.dateTime.year())).fontWeight(.light)
                    Spacer()
                    Text(today.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                        .font(.system(size: 20 * scale, weight: .semibold))
                        .foregroundStyle(.red)
                }
                .font(.system(size: 44 * scale))
                .padding(.horizontal, 20 * scale)
                .frame(height: 76 * scale)
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { column in
                        Text(days[column].start.formatted(.dateTime.weekday(.wide)))
                            .font(.system(size: 16 * scale, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.trailing, 10 * scale)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }.frame(height: 32 * scale)
                ForEach(0..<weeks, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { column in
                            cell(days[row * 7 + column], height: height, scale: scale)
                                .frame(width: geo.size.width / 7, height: height, alignment: .top)
                                .clipped()
                        }
                    }
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor).ignoresSafeArea())
    }

    private func cell(_ day: DateInterval, height: CGFloat, scale: CGFloat) -> some View {
        let current = calendar.isDate(day.start, inSameDayAs: today)
        let inMonth = calendar.isDate(day.start, equalTo: today, toGranularity: .month)
        let items = events.filter { occurs(start: $0.startDate, end: $0.endDate, on: day) }
        let capacity = max(1, Int((height / scale - 38) / 24))
        let pages = max(1, (items.count + capacity - 1) / capacity)
        let offset = page % pages * capacity
        return VStack(spacing: 2 * scale) {
            HStack {
                if pages > 1 {
                    Text("\(page % pages + 1)/\(pages)")
                        .font(.system(size: 12 * scale)).foregroundStyle(.secondary)
                }
                Spacer()
                Text(day.start.formatted(.dateTime.day()))
                    .font(.system(size: 18 * scale, weight: current ? .bold : .medium))
                    .foregroundColor(current ? .white : (inMonth ? .primary : .secondary))
                    .frame(width: 30 * scale, height: 30 * scale)
                    .background(current ? Color.red : Color.clear, in: Circle())
            }
            ForEach(offset..<min(offset + capacity, items.count), id: \.self) { index in
                eventRow(items[index], day: day, scale: scale)
            }
            Spacer(minLength: 0)
        }
        .padding(3 * scale)
        .background(
            current
                ? Color.red.opacity(0.06)
                : Color.primary.opacity(calendar.isDateInWeekend(day.start) ? 0.045 : 0)
        )
        .overlay(Rectangle().strokeBorder(Color.secondary.opacity(0.22), lineWidth: 0.5))
    }

    private func eventRow(_ event: EKEvent, day: DateInterval, scale: CGFloat) -> some View {
        let tint = Color(cgColor: event.calendar.cgColor)
        return HStack(spacing: 4 * scale) {
            Capsule().fill(tint).frame(width: 4 * scale)
            if !event.isAllDay && event.startDate >= day.start {
                Text(event.startDate.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 12 * scale, weight: .semibold)).fixedSize()
            }
            Text(event.title ?? "Untitled")
                .font(.system(size: 15 * scale, weight: .bold))
                .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
        }
        .lineLimit(1)
        .frame(height: 22 * scale)
        .background(
            tint.opacity(event.isAllDay ? 0.28 : 0.15),
            in: RoundedRectangle(cornerRadius: 4 * scale))
    }
}
