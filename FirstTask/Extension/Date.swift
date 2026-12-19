import Foundation

extension Date {
    var startOfDay: Date {
        startOfDay(with: .current)
    }

    var endOfDay: Date {
        endOfDay(with: .current)
    }

    var startOfNextDay: Date {
        startOfNextDay(with: .current)
    }

    func startOfDay(with calendar: Calendar) -> Date {
        calendar.startOfDay(for: self)
    }

    func endOfDay(with calendar: Calendar) -> Date {
        var components = DateComponents()
        components.day = 1
        components.second = -1
        let start = startOfDay(with: calendar)
        return calendar.date(byAdding: components, to: start) ?? start.addingTimeInterval(24 * 60 * 60 - 1)
    }

    func startOfNextDay(with calendar: Calendar) -> Date {
        var components = DateComponents()
        components.day = 1
        let start = startOfDay(with: calendar)
        return calendar.date(byAdding: components, to: start) ?? start.addingTimeInterval(24 * 60 * 60)
    }
}
