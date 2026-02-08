import Foundation
import SwiftUI
internal import Combine

final class AppState: ObservableObject {
    @Published var tripInput: TripInput
    @Published var plan: PlanSummary?
    @Published var reminders: [ReminderPreview]
    @Published var remindersEnabled: Bool
    @Published var isGenerating: Bool
    @Published var hasCompletedSetup: Bool

    // Globe-centric state
    @Published var flights: [Flight] = []
    @Published var selectedFlightID: UUID?

    private let generator = PlanGenerator()
    private let reminderBuilder = ReminderBuilder()
    private let airportDB = AirportDatabase.shared

    private static let flightsKey = "savedFlights"

    init() {
        self.tripInput = TripInput.defaults()
        self.plan = nil
        self.reminders = []
        self.remindersEnabled = false
        self.isGenerating = false
        self.hasCompletedSetup = false

        loadFlights()
    }

    // MARK: - Persistence

    private func loadFlights() {
        guard let data = UserDefaults.standard.data(forKey: Self.flightsKey) else { return }
        do {
            let decoded = try JSONDecoder().decode([Flight].self, from: data)
            flights = decoded
        } catch {
            print("Failed to load flights: \(error)")
        }
    }

    private func saveFlights() {
        do {
            let data = try JSONEncoder().encode(flights)
            UserDefaults.standard.set(data, forKey: Self.flightsKey)
        } catch {
            print("Failed to save flights: \(error)")
        }
    }

    // MARK: - Statistics

    var totalFlightHours: Double {
        flights.reduce(0) { $0 + $1.totalFlightHours }
    }

    var flightCount: Int {
        flights.count
    }

    var uniqueAirportsVisited: Int {
        var airports = Set<String>()
        for flight in flights {
            airports.insert(flight.origin.id)
            airports.insert(flight.destination.id)
        }
        return airports.count
    }

    @MainActor
    func generatePlan() async {
        isGenerating = true
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        let newPlan = generator.generate(from: tripInput)
        plan = newPlan
        reminders = reminderBuilder.previews(for: newPlan)
        isGenerating = false
    }

    func reset() {
        plan = nil
        reminders = []
        remindersEnabled = false
        hasCompletedSetup = false
    }

    // MARK: - Flight Management

    var selectedFlight: Flight? {
        guard let id = selectedFlightID else { return nil }
        return flights.first { $0.id == id }
    }

    func addFlight(from input: TripInput) -> Flight? {
        guard let flight = Flight.fromTripInput(input, database: airportDB) else {
            HapticManager.error()
            return nil
        }
        flights.append(flight)
        selectedFlightID = flight.id
        saveFlights()
        HapticManager.success()
        return flight
    }

    func addFlight(
        from input: TripInput,
        isReturn: Bool,
        returnDeparture: Date?,
        returnArrival: Date?
    ) -> Flight? {
        guard let flight = Flight.fromTripInput(
            input,
            isReturn: isReturn,
            returnDeparture: returnDeparture,
            returnArrival: returnArrival,
            database: airportDB
        ) else {
            HapticManager.error()
            return nil
        }
        flights.append(flight)
        selectedFlightID = flight.id
        saveFlights()
        RecentAirportsManager.shared.addRecents(from: flight)
        HapticManager.success()
        return flight
    }

    func addFlight(_ flight: Flight) {
        flights.append(flight)
        selectedFlightID = flight.id
        saveFlights()
        RecentAirportsManager.shared.addRecents(from: flight)
        HapticManager.success()
    }

    func updateFlight(_ flight: Flight) {
        if let index = flights.firstIndex(where: { $0.id == flight.id }) {
            flights[index] = flight
            saveFlights()
            RecentAirportsManager.shared.addRecents(from: flight)
            HapticManager.success()
        }
    }

    func removeFlight(_ flight: Flight) {
        flights.removeAll { $0.id == flight.id }
        if selectedFlightID == flight.id {
            selectedFlightID = flights.first?.id
        }
        saveFlights()
    }

    func removeFlight(id: UUID) {
        flights.removeAll { $0.id == id }
        if selectedFlightID == id {
            selectedFlightID = flights.first?.id
        }
        saveFlights()
    }

    func selectFlight(_ flight: Flight?) {
        selectedFlightID = flight?.id
    }

    func selectFlight(id: UUID?) {
        selectedFlightID = id
    }

    @MainActor
    func generatePlan(for flight: Flight) async {
        // Create a temporary TripInput from the flight for plan generation
        let input = TripInput(
            fromAirportCode: flight.origin.id,
            toAirportCode: flight.destination.id,
            departure: flight.departure,
            arrival: flight.arrival,
            stayLengthDays: flight.stayLengthDays,
            habitBedtime: tripInput.habitBedtime,
            habitWake: tripInput.habitWake,
            preTripAdjustment: tripInput.preTripAdjustment
        )
        isGenerating = true
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        let newPlan = generator.generate(from: input)
        plan = newPlan
        reminders = reminderBuilder.previews(for: newPlan)
        isGenerating = false
        HapticManager.success()
    }
}
