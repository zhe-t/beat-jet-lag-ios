import Foundation
import CoreLocation

struct Airport: Identifiable, Equatable, Hashable, Codable {
    let id: String // IATA code
    let name: String
    let city: String
    let coordinate: CLLocationCoordinate2D
    let timezone: TimeZone

    static func == (lhs: Airport, rhs: Airport) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case id, name, city, latitude, longitude, timezoneIdentifier
    }

    init(id: String, name: String, city: String, coordinate: CLLocationCoordinate2D, timezone: TimeZone) {
        self.id = id
        self.name = name
        self.city = city
        self.coordinate = coordinate
        self.timezone = timezone
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        city = try container.decode(String.self, forKey: .city)
        let latitude = try container.decode(Double.self, forKey: .latitude)
        let longitude = try container.decode(Double.self, forKey: .longitude)
        coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let timezoneIdentifier = try container.decode(String.self, forKey: .timezoneIdentifier)
        timezone = TimeZone(identifier: timezoneIdentifier) ?? TimeZone.current
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(city, forKey: .city)
        try container.encode(coordinate.latitude, forKey: .latitude)
        try container.encode(coordinate.longitude, forKey: .longitude)
        try container.encode(timezone.identifier, forKey: .timezoneIdentifier)
    }
}

final class AirportDatabase {
    static let shared = AirportDatabase()

    private let airports: [String: Airport]

    private init() {
        var dict: [String: Airport] = [:]

        // Load from bundled JSON file
        if let url = Bundle.main.url(forResource: "airports", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let jsonAirports = try? JSONDecoder().decode([JSONAirport].self, from: data) {

            for json in jsonAirports {
                if let tz = TimeZone(identifier: json.tz) {
                    let airport = Airport(
                        id: json.code,
                        name: json.name,
                        city: json.city,
                        coordinate: CLLocationCoordinate2D(latitude: json.lat, longitude: json.lon),
                        timezone: tz
                    )
                    dict[json.code] = airport
                }
            }
        }

        // Fallback: add essential airports if JSON loading failed
        if dict.isEmpty {
            dict["LHR"] = Airport(id: "LHR", name: "Heathrow", city: "London", coordinate: CLLocationCoordinate2D(latitude: 51.47, longitude: -0.4543), timezone: TimeZone(identifier: "Europe/London")!)
            dict["JFK"] = Airport(id: "JFK", name: "John F. Kennedy International", city: "New York", coordinate: CLLocationCoordinate2D(latitude: 40.6413, longitude: -73.7781), timezone: TimeZone(identifier: "America/New_York")!)
            dict["LAX"] = Airport(id: "LAX", name: "Los Angeles International", city: "Los Angeles", coordinate: CLLocationCoordinate2D(latitude: 33.9425, longitude: -118.4081), timezone: TimeZone(identifier: "America/Los_Angeles")!)
            dict["SIN"] = Airport(id: "SIN", name: "Singapore Changi", city: "Singapore", coordinate: CLLocationCoordinate2D(latitude: 1.3644, longitude: 103.9915), timezone: TimeZone(identifier: "Asia/Singapore")!)
            dict["NRT"] = Airport(id: "NRT", name: "Narita International", city: "Tokyo", coordinate: CLLocationCoordinate2D(latitude: 35.772, longitude: 140.3929), timezone: TimeZone(identifier: "Asia/Tokyo")!)
            dict["DXB"] = Airport(id: "DXB", name: "Dubai International", city: "Dubai", coordinate: CLLocationCoordinate2D(latitude: 25.2532, longitude: 55.3657), timezone: TimeZone(identifier: "Asia/Dubai")!)
            dict["SYD"] = Airport(id: "SYD", name: "Sydney Kingsford Smith", city: "Sydney", coordinate: CLLocationCoordinate2D(latitude: -33.9399, longitude: 151.1753), timezone: TimeZone(identifier: "Australia/Sydney")!)
            dict["CDG"] = Airport(id: "CDG", name: "Charles de Gaulle", city: "Paris", coordinate: CLLocationCoordinate2D(latitude: 49.0097, longitude: 2.5479), timezone: TimeZone(identifier: "Europe/Paris")!)
        }

        self.airports = dict
    }

    func airport(for code: String) -> Airport? {
        airports[code.uppercased()]
    }

    var allAirports: [Airport] {
        Array(airports.values).sorted { $0.city < $1.city }
    }

    func search(query: String) -> [Airport] {
        guard !query.isEmpty else { return allAirports }
        let lowercased = query.lowercased()
        return allAirports.filter { airport in
            airport.id.lowercased().contains(lowercased) ||
            airport.city.lowercased().contains(lowercased) ||
            airport.name.lowercased().contains(lowercased)
        }
    }

    func nearestAirport(to coordinate: CLLocationCoordinate2D) -> Airport? {
        let userLocation = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)

        var nearestAirport: Airport?
        var shortestDistance: CLLocationDistance = .infinity

        for airport in allAirports {
            let airportLocation = CLLocation(latitude: airport.coordinate.latitude, longitude: airport.coordinate.longitude)
            let distance = userLocation.distance(from: airportLocation)

            if distance < shortestDistance {
                shortestDistance = distance
                nearestAirport = airport
            }
        }

        return nearestAirport
    }
}

// MARK: - JSON Decoding

private struct JSONAirport: Decodable {
    let code: String
    let name: String
    let city: String
    let lat: Double
    let lon: Double
    let tz: String
}
