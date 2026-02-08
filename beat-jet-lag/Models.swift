import Foundation

struct TripInput: Equatable {
    var fromAirportCode: String
    var toAirportCode: String
    var departure: Date
    var arrival: Date
    var stayLengthDays: Int
    var habitBedtime: DateComponents?
    var habitWake: DateComponents?
    var preTripAdjustment: Bool

    static func defaults(now: Date = Date()) -> TripInput {
        let calendar = Calendar.current
        let departure = calendar.date(byAdding: .day, value: 7, to: now) ?? now
        let arrival = calendar.date(byAdding: .hour, value: 8, to: departure) ?? departure
        return TripInput(
            fromAirportCode: "LHR",
            toAirportCode: "JFK",
            departure: departure,
            arrival: arrival,
            stayLengthDays: 5,
            habitBedtime: DateComponents(hour: 23, minute: 0),
            habitWake: DateComponents(hour: 7, minute: 0),
            preTripAdjustment: false
        )
    }
}

enum PlanEntryType: String, CaseIterable {
    case sleep
    case light
    case dark
    case nap
    case flight

    var iconName: String {
        switch self {
        case .sleep: return "bed.double"
        case .light: return "sun.max"
        case .dark: return "moon.stars"
        case .nap: return "zzz"
        case .flight: return "airplane"
        }
    }
}

struct PlanEntry: Identifiable, Equatable {
    var id = UUID()
    var title: String
    var timeRange: String
    var type: PlanEntryType
    var iconName: String
}

struct PlanDay: Identifiable, Equatable {
    var id = UUID()
    var date: Date
    var entries: [PlanEntry]
}

struct PlanSummary: Equatable {
    var days: [PlanDay]
    var highlights: [String]
}

struct ReminderPreview: Identifiable, Equatable {
    var id = UUID()
    var time: String
    var message: String
}
