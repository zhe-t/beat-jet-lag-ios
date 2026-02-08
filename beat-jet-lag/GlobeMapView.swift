import SwiftUI
import MapKit
import CoreLocation

struct GlobeMapView: View {
    let flights: [Flight]
    let selectedFlightID: UUID?
    let highlightAllFlights: Bool
    let showAllAirports: Bool
    let userLocation: CLLocationCoordinate2D?
    let onFlightSelected: (Flight?) -> Void
    let onMapTapped: () -> Void

    @State private var cameraPosition: MapCameraPosition = .camera(
        MapCamera(
            centerCoordinate: CLLocationCoordinate2D(latitude: 30, longitude: 0),
            distance: 50_000_000, // 50,000 km - shows full 3D globe
            heading: 0,
            pitch: 0
        )
    )

    var body: some View {
        MapReader { proxy in
            Map(position: $cameraPosition, interactionModes: [.pan, .rotate, .zoom, .pitch]) {
                // User location marker
                if let userLocation {
                    Annotation("You", coordinate: userLocation) {
                        UserLocationMarker()
                    }
                }

                // Flight routes as geodesic polylines
                ForEach(flights) { flight in
                    let isSelected = highlightAllFlights || flight.id == selectedFlightID

                    // Flight arc
                    MapPolyline(coordinates: [flight.origin.coordinate, flight.destination.coordinate], contourStyle: .geodesic)
                        .stroke(
                            isSelected ? Color(AppTheme.flightArcSelectedUIColor) :
                                (flight.isPast ? Color(AppTheme.flightArcPastUIColor) : Color(AppTheme.flightArcUIColor)),
                            lineWidth: isSelected ? 3 : 2
                        )

                    // Origin marker
                    Annotation(flight.origin.id, coordinate: flight.origin.coordinate) {
                        AirportMarkerView(
                            code: flight.origin.id,
                            isSelected: isSelected,
                            onTap: {
                                HapticManager.selectionChanged()
                                onFlightSelected(flight)
                            }
                        )
                    }

                    // Destination marker
                    Annotation(flight.destination.id, coordinate: flight.destination.coordinate) {
                        AirportMarkerView(
                            code: flight.destination.id,
                            isSelected: isSelected,
                            onTap: {
                                HapticManager.selectionChanged()
                                onFlightSelected(flight)
                            }
                        )
                    }

                    // Duration label at midpoint
                    let midpoint = midpoint(from: flight.origin.coordinate, to: flight.destination.coordinate)
                    let hours = Int(flight.arrival.timeIntervalSince(flight.departure) / 3600)
                    if hours > 0 {
                        Annotation("", coordinate: midpoint) {
                            DurationBadge(hours: hours, isReturn: flight.isReturn)
                        }
                    }
                }

                // All airports if toggled
                if showAllAirports {
                    let flightAirportCodes = Set(flights.flatMap { [$0.origin.id, $0.destination.id] })
                    ForEach(AirportDatabase.shared.allAirports.filter { !flightAirportCodes.contains($0.id) }) { airport in
                        Annotation("", coordinate: airport.coordinate) {
                            Circle()
                                .fill(Color.gray.opacity(0.5))
                                .frame(width: 6, height: 6)
                        }
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
            .mapControlVisibility(.hidden)
            .onTapGesture { location in
                // Check if we tapped outside any marker
                if let coord = proxy.convert(location, from: .local) {
                    // Simple tap on map - deselect
                    let tappedOnFlight = flights.contains { flight in
                        let originDist = distance(from: coord, to: flight.origin.coordinate)
                        let destDist = distance(from: coord, to: flight.destination.coordinate)
                        return originDist < 500_000 || destDist < 500_000 // 500km threshold
                    }
                    if !tappedOnFlight && selectedFlightID != nil {
                        onMapTapped()
                    }
                }
            }
            .onChange(of: selectedFlightID) { _, newID in
                if let newID,
                   let flight = flights.first(where: { $0.id == newID }) {
                    let mid = midpoint(from: flight.origin.coordinate, to: flight.destination.coordinate)
                    let flightDistance = flight.origin.coordinate.distance(to: flight.destination.coordinate)
                    let cameraDistance = max(flightDistance * 4, 8_000_000)

                    withAnimation(.easeInOut(duration: 0.8)) {
                        cameraPosition = .camera(
                            MapCamera(
                                centerCoordinate: mid,
                                distance: cameraDistance,
                                heading: 0,
                                pitch: 45
                            )
                        )
                    }
                }
            }
        }
        .colorScheme(.dark)
    }

    private func midpoint(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> CLLocationCoordinate2D {
        let lat1 = from.latitude * .pi / 180
        let lon1 = from.longitude * .pi / 180
        let lat2 = to.latitude * .pi / 180
        let lon2 = to.longitude * .pi / 180

        let dLon = lon2 - lon1
        let bx = cos(lat2) * cos(dLon)
        let by = cos(lat2) * sin(dLon)

        let lat3 = atan2(sin(lat1) + sin(lat2), sqrt((cos(lat1) + bx) * (cos(lat1) + bx) + by * by))
        let lon3 = lon1 + atan2(by, cos(lat1) + bx)

        return CLLocationCoordinate2D(latitude: lat3 * 180 / .pi, longitude: lon3 * 180 / .pi)
    }

    private func distance(from: CLLocationCoordinate2D, to: CLLocationCoordinate2D) -> CLLocationDistance {
        CLLocation(latitude: from.latitude, longitude: from.longitude)
            .distance(from: CLLocation(latitude: to.latitude, longitude: to.longitude))
    }
}

// MARK: - Supporting Views

struct AirportMarkerView: View {
    let code: String
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(code)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(isSelected ? Color(AppTheme.flightArcSelectedUIColor) : Color(AppTheme.airportMarkerUIColor))
                )
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.8), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
        }
        .buttonStyle(.plain)
    }
}

struct DurationBadge: View {
    let hours: Int
    var isReturn: Bool = false

    var body: some View {
        HStack(spacing: 2) {
            if isReturn {
                Image(systemName: "arrow.left.arrow.right")
                    .font(.system(size: 8, weight: .semibold))
            }
            Text("\(hours)h")
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(.white.opacity(0.9))
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.7))
        )
    }
}

struct UserLocationMarker: View {
    @State private var isPulsing = false

    var body: some View {
        ZStack {
            // Pulsing ring
            Circle()
                .fill(Color.blue.opacity(0.3))
                .frame(width: 24, height: 24)
                .scaleEffect(isPulsing ? 1.5 : 1.0)
                .opacity(isPulsing ? 0 : 0.6)

            // Main dot
            Circle()
                .fill(Color.blue)
                .frame(width: 12, height: 12)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: 2)
                )
                .shadow(color: .blue.opacity(0.5), radius: 4, y: 2)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: false)) {
                isPulsing = true
            }
        }
    }
}

// MARK: - CLLocationCoordinate2D Extension

extension CLLocationCoordinate2D {
    func distance(to other: CLLocationCoordinate2D) -> CLLocationDistance {
        CLLocation(latitude: self.latitude, longitude: self.longitude)
            .distance(from: CLLocation(latitude: other.latitude, longitude: other.longitude))
    }
}
