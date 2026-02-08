import Foundation

enum TimeFormatters {
    static let timeOnly: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    static let dayLabel: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "E, MMM d"
        return formatter
    }()

    static func timeOnly(in timezone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        formatter.timeZone = timezone
        return formatter
    }

    static func dayLabel(in timezone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "E, MMM d"
        formatter.timeZone = timezone
        return formatter
    }
}

struct PlanGenerator {
    func generate(from input: TripInput) -> PlanSummary {
        let calendar = Calendar.current

        // Get destination timezone
        let destTimezone = AirportDatabase.shared.airport(for: input.toAirportCode)?.timezone ?? .current
        let originTimezone = AirportDatabase.shared.airport(for: input.fromAirportCode)?.timezone ?? .current

        // Create formatters for destination timezone
        let destTimeFormatter = TimeFormatters.timeOnly(in: destTimezone)
        let destDayFormatter = TimeFormatters.dayLabel(in: destTimezone)

        // Day 0: Departure day
        let day0 = calendar.startOfDay(for: input.departure)

        // Day 1: Arrival day (in destination timezone)
        let day1 = calendar.startOfDay(for: input.arrival)

        // Day 2: Day after arrival
        let day2 = calendar.date(byAdding: .day, value: 1, to: day1) ?? day1

        // Calculate flight duration
        let flightDuration = input.arrival.timeIntervalSince(input.departure)
        let flightHours = Int(flightDuration / 3600)

        // Flight departure entry
        let departureEntry = PlanEntry(
            title: "Depart \(input.fromAirportCode)",
            timeRange: formatTime(input.departure, timezone: originTimezone) + " \(input.fromAirportCode) time",
            type: .flight,
            iconName: PlanEntryType.flight.iconName
        )

        // Sleep on flight - recommend sleeping if flight > 4 hours
        var day0Entries = [departureEntry]
        if flightHours >= 4 {
            let sleepStart = calendar.date(byAdding: .hour, value: 2, to: input.departure) ?? input.departure
            let sleepEnd = calendar.date(byAdding: .hour, value: min(flightHours - 1, 6), to: sleepStart) ?? sleepStart

            let flightSleepEntry = PlanEntry(
                title: "Sleep on flight",
                timeRange: "\(formatTime(sleepStart, timezone: originTimezone)) – \(formatTime(sleepEnd, timezone: originTimezone))",
                type: .sleep,
                iconName: PlanEntryType.sleep.iconName
            )
            day0Entries.append(flightSleepEntry)
        }

        // Arrival entry
        let arrivalEntry = PlanEntry(
            title: "Arrive \(input.toAirportCode)",
            timeRange: formatTime(input.arrival, timezone: destTimezone) + " \(input.toAirportCode) time",
            type: .flight,
            iconName: PlanEntryType.flight.iconName
        )

        // Calculate arrival hour in destination timezone
        var destCalendar = Calendar.current
        destCalendar.timeZone = destTimezone
        let arrivalHour = destCalendar.component(.hour, from: input.arrival)

        // Day 1 entries based on arrival time
        var day1Entries: [PlanEntry] = [arrivalEntry]

        if arrivalHour < 12 {
            // Morning arrival
            day1Entries.append(PlanEntry(
                title: "Get bright light",
                timeRange: "Now until noon \(input.toAirportCode) time",
                type: .light,
                iconName: PlanEntryType.light.iconName
            ))
            day1Entries.append(PlanEntry(
                title: "Avoid napping",
                timeRange: "Stay awake until evening",
                type: .dark,
                iconName: "exclamationmark.triangle"
            ))
            day1Entries.append(PlanEntry(
                title: "Target bedtime",
                timeRange: "10:00 PM – 11:00 PM \(input.toAirportCode) time",
                type: .sleep,
                iconName: PlanEntryType.sleep.iconName
            ))
        } else if arrivalHour < 18 {
            // Afternoon arrival
            day1Entries.append(PlanEntry(
                title: "Get outdoor light",
                timeRange: "30 min walk recommended",
                type: .light,
                iconName: PlanEntryType.light.iconName
            ))
            day1Entries.append(PlanEntry(
                title: "Light dinner",
                timeRange: "6:00 PM – 7:00 PM \(input.toAirportCode) time",
                type: .nap,
                iconName: "fork.knife"
            ))
            day1Entries.append(PlanEntry(
                title: "Target bedtime",
                timeRange: "10:00 PM – 11:00 PM \(input.toAirportCode) time",
                type: .sleep,
                iconName: PlanEntryType.sleep.iconName
            ))
        } else {
            // Evening arrival
            day1Entries.append(PlanEntry(
                title: "Avoid bright screens",
                timeRange: "Now until sleep",
                type: .dark,
                iconName: PlanEntryType.dark.iconName
            ))
            day1Entries.append(PlanEntry(
                title: "Sleep when tired",
                timeRange: "Don't force sleep too early",
                type: .sleep,
                iconName: PlanEntryType.sleep.iconName
            ))
        }

        // Day 2 entries
        let day2Entries = [
            PlanEntry(
                title: "Morning sunlight",
                timeRange: "7:00 AM – 9:00 AM \(input.toAirportCode) time",
                type: .light,
                iconName: PlanEntryType.light.iconName
            ),
            PlanEntry(
                title: "Stay active",
                timeRange: "Exercise if possible",
                type: .light,
                iconName: "figure.walk"
            ),
            PlanEntry(
                title: "Regular bedtime",
                timeRange: "10:00 PM – 11:00 PM \(input.toAirportCode) time",
                type: .sleep,
                iconName: PlanEntryType.sleep.iconName
            )
        ]

        // Highlights based on actual flight
        let timezoneShift = calculateTimezoneShift(from: originTimezone, to: destTimezone)
        let shiftDirection = timezoneShift >= 0 ? "ahead" : "behind"

        let highlights = [
            "\(input.toAirportCode) is \(abs(timezoneShift))h \(shiftDirection) of \(input.fromAirportCode)",
            "Flight duration: ~\(flightHours) hours",
            "Get sunlight to adjust faster"
        ]

        return PlanSummary(
            days: [
                PlanDay(date: day0, entries: day0Entries),
                PlanDay(date: day1, entries: day1Entries),
                PlanDay(date: day2, entries: day2Entries)
            ],
            highlights: highlights
        )
    }

    private func formatTime(_ date: Date, timezone: TimeZone) -> String {
        let formatter = TimeFormatters.timeOnly(in: timezone)
        return formatter.string(from: date)
    }

    private func calculateTimezoneShift(from origin: TimeZone, to destination: TimeZone) -> Int {
        let originOffset = origin.secondsFromGMT()
        let destOffset = destination.secondsFromGMT()
        return (destOffset - originOffset) / 3600
    }
}

struct ReminderBuilder {
    func previews(for plan: PlanSummary) -> [ReminderPreview] {
        var previews: [ReminderPreview] = []
        let sample = [
            ReminderPreview(time: "Tonight", message: "Try to sleep now to align with destination time."),
            ReminderPreview(time: "Morning", message: "Good morning! Time to get some sunlight."),
            ReminderPreview(time: "Evening", message: "Bedtime in 30 minutes — start winding down.")
        ]
        previews.append(contentsOf: sample)
        if plan.highlights.isEmpty {
            return previews
        }
        return previews
    }
}
