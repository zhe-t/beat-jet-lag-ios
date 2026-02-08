import Foundation

struct Flight: Identifiable, Equatable, Codable {
    let id: UUID
    let origin: Airport
    let destination: Airport
    let departure: Date
    let arrival: Date
    let stayLengthDays: Int

    // Return flight fields
    let isReturn: Bool
    let returnDeparture: Date?
    let returnArrival: Date?

    init(
        id: UUID = UUID(),
        origin: Airport,
        destination: Airport,
        departure: Date,
        arrival: Date,
        stayLengthDays: Int,
        isReturn: Bool = false,
        returnDeparture: Date? = nil,
        returnArrival: Date? = nil
    ) {
        self.id = id
        self.origin = origin
        self.destination = destination
        self.departure = departure
        self.arrival = arrival
        self.stayLengthDays = stayLengthDays
        self.isReturn = isReturn
        self.returnDeparture = returnDeparture
        self.returnArrival = returnArrival
    }

    var routeLabel: String {
        "\(origin.id) → \(destination.id)"
    }

    var timezoneOffset: Int {
        let originOffset = origin.timezone.secondsFromGMT()
        let destinationOffset = destination.timezone.secondsFromGMT()
        return (destinationOffset - originOffset) / 3600
    }

    var isPast: Bool {
        if isReturn, let returnArrival {
            return returnArrival < Date()
        }
        return arrival < Date()
    }

    var isUpcoming: Bool {
        departure > Date()
    }

    var isActive: Bool {
        let now = Date()
        if isReturn, let returnArrival {
            return departure <= now && returnArrival >= now
        }
        return departure <= now && arrival >= now
    }

    // MARK: - Duration Computed Properties

    var durationHours: Double {
        arrival.timeIntervalSince(departure) / 3600
    }

    var returnDurationHours: Double? {
        guard isReturn, let returnDeparture, let returnArrival else { return nil }
        return returnArrival.timeIntervalSince(returnDeparture) / 3600
    }

    var totalFlightHours: Double {
        durationHours + (returnDurationHours ?? 0)
    }

    static func fromTripInput(_ input: TripInput, database: AirportDatabase = .shared) -> Flight? {
        guard let origin = database.airport(for: input.fromAirportCode),
              let destination = database.airport(for: input.toAirportCode) else {
            return nil
        }
        return Flight(
            origin: origin,
            destination: destination,
            departure: input.departure,
            arrival: input.arrival,
            stayLengthDays: input.stayLengthDays
        )
    }

    static func fromTripInput(
        _ input: TripInput,
        isReturn: Bool,
        returnDeparture: Date?,
        returnArrival: Date?,
        database: AirportDatabase = .shared
    ) -> Flight? {
        guard let origin = database.airport(for: input.fromAirportCode),
              let destination = database.airport(for: input.toAirportCode) else {
            return nil
        }
        return Flight(
            origin: origin,
            destination: destination,
            departure: input.departure,
            arrival: input.arrival,
            stayLengthDays: input.stayLengthDays,
            isReturn: isReturn,
            returnDeparture: returnDeparture,
            returnArrival: returnArrival
        )
    }
}
