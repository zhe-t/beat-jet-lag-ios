//
//  beat_jet_lagTests.swift
//  beat-jet-lagTests
//
//  Created by Zhe on 08/02/2026.
//

import Testing
@testable import beat_jet_lag

struct beat_jet_lagTests {

    @Test func planGeneratorProducesDays() async throws {
        let input = TripInput(
            fromAirportCode: "JFK",
            toAirportCode: "CDG",
            departure: Date(timeIntervalSince1970: 1_700_000_000),
            arrival: Date(timeIntervalSince1970: 1_700_028_800),
            stayLengthDays: 5,
            habitBedtime: DateComponents(hour: 23, minute: 0),
            habitWake: DateComponents(hour: 7, minute: 0),
            preTripAdjustment: false
        )
        let plan = PlanGenerator().generate(from: input)
        #expect(plan.days.count >= 2)
        #expect(plan.days.first?.entries.first?.type == .flight)
    }

    @Test func reminderBuilderCreatesPreviews() async throws {
        let input = TripInput.defaults(now: Date(timeIntervalSince1970: 1_700_000_000))
        let plan = PlanGenerator().generate(from: input)
        let reminders = ReminderBuilder().previews(for: plan)
        #expect(reminders.count >= 3)
    }

    @Test func timeFormattersProduceString() async throws {
        let original = TimeFormatters.timeOnly.timeZone
        TimeFormatters.timeOnly.timeZone = TimeZone(secondsFromGMT: 0)
        defer { TimeFormatters.timeOnly.timeZone = original }

        let date = Date(timeIntervalSince1970: 0)
        let formatted = TimeFormatters.timeOnly.string(from: date)
        #expect(formatted.contains(":"))
    }

}
