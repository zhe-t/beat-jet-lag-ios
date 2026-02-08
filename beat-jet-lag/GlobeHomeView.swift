import SwiftUI
import CoreLocation

struct GlobeHomeView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var locationManager = LocationManager()
    @State private var showAddFlightSheet = false
    @State private var showFlightDetail = false
    @State private var showAllAirports = false
    @State private var appear = false

    var body: some View {
        ZStack {
            // Globe as full background
            GlobeMapView(
                flights: appState.flights,
                selectedFlightID: appState.selectedFlightID,
                highlightAllFlights: showAllFlights,
                showAllAirports: showAllAirports,
                userLocation: locationManager.location?.coordinate,
                onFlightSelected: { flight in
                    if let flight {
                        HapticManager.selectionChanged()
                        showAllFlights = false
                        appState.selectFlight(flight)
                        showFlightDetail = true
                    }
                },
                onMapTapped: {
                    if appState.selectedFlightID != nil && !showFlightDetail {
                        appState.selectFlight(nil as Flight?)
                    }
                }
            )

            // Overlay UI
            VStack(spacing: 0) {
                // Header section with flight chips
                VStack(spacing: 12) {
                    // Header row with title and toggle
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Your Flights")
                                .font(AppFont.display(26))
                                .foregroundStyle(.white)

                            Text(flightCountText)
                                .font(AppFont.body(14))
                                .foregroundStyle(.white.opacity(0.7))
                        }

                        Spacer()

                        // Airport toggle button
                        Button(action: {
                            HapticManager.softTap()
                            withAnimation(.easeInOut(duration: 0.3)) {
                                showAllAirports.toggle()
                            }
                        }) {
                            Image(systemName: showAllAirports ? "mappin.circle.fill" : "mappin.circle")
                                .font(.system(size: 24))
                                .foregroundStyle(showAllAirports ? AppTheme.accent : .white.opacity(0.7))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                    // Stats row
                    if !appState.flights.isEmpty {
                        statsRow
                            .opacity(appear ? 1 : 0)
                            .offset(y: appear ? 0 : -5)
                    }

                    // Flight chips below header
                    if !appState.flights.isEmpty {
                        flightChipsRow
                            .opacity(appear ? 1 : 0)
                            .offset(y: appear ? 0 : -10)
                    }
                }
                .padding(.bottom, 12)
                .background(
                    LinearGradient(
                        colors: [
                            Color.black.opacity(0.7),
                            Color.black.opacity(0.4),
                            Color.clear
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                Spacer()

                // FAB at bottom
                addFlightButton
                    .opacity(appear ? 1 : 0)
                    .scaleEffect(appear ? 1 : 0.8)
                    .padding(.bottom, 32)
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                appear = true
            }
            // Request user location for globe display
            locationManager.requestLocation()
        }
        .sheet(isPresented: $showAddFlightSheet) {
            NavigationStack {
                AddFlightSheet(onAdd: { flight in
                    showAddFlightSheet = false
                    // Generate plan for the new flight
                    Task {
                        await appState.generatePlan(for: flight)
                    }
                })
            }
            .presentationDetents([.large])
        }
        .sheet(isPresented: $showFlightDetail) {
            if let flight = appState.selectedFlight {
                NavigationStack {
                    FlightDetailSheet(
                        flight: flight,
                        onViewPlan: {
                            showFlightDetail = false
                            Task {
                                await appState.generatePlan(for: flight)
                            }
                        },
                        onDelete: {
                            appState.removeFlight(flight)
                            showFlightDetail = false
                        },
                        onEdit: { updatedFlight in
                            appState.updateFlight(updatedFlight)
                            showFlightDetail = false
                        }
                    )
                }
                .presentationDetents([.medium, .large])
            }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            StatBadge(
                value: String(format: "%.0f", appState.totalFlightHours),
                label: "hours"
            )
            StatBadge(
                value: "\(appState.flightCount)",
                label: appState.flightCount == 1 ? "flight" : "flights"
            )
            StatBadge(
                value: "\(appState.uniqueAirportsVisited)",
                label: "airports"
            )
            Spacer()
        }
        .padding(.horizontal, 20)
    }

    private var flightCountText: String {
        let count = appState.flights.count
        switch count {
        case 0:
            return "Add your first flight to get started"
        case 1:
            return "1 trip planned"
        default:
            return "\(count) trips planned"
        }
    }

    @State private var showAllFlights = false

    private var allFlightsSelected: Bool {
        appState.selectedFlightID == nil && showAllFlights
    }

    private var flightChipsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                // Show All button
                Button(action: {
                    HapticManager.selectionChanged()
                    showAllFlights.toggle()
                    if showAllFlights {
                        appState.selectFlight(nil as Flight?)
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "globe")
                            .font(.system(size: 12, weight: .semibold))
                        Text("All")
                            .font(AppFont.title(14))
                    }
                    .foregroundStyle(allFlightsSelected ? .white : AppTheme.ink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(allFlightsSelected ? AppTheme.accent : Color.white.opacity(0.9))
                    )
                    .overlay(
                        Capsule()
                            .stroke(allFlightsSelected ? Color.clear : AppTheme.border, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 3)
                }

                // Flight chips - collapsed if > 2
                if appState.flights.count > 2 {
                    // Show first flight + "X more" chip
                    if let firstFlight = appState.flights.first {
                        FlightChip(
                            flight: firstFlight,
                            isSelected: firstFlight.id == appState.selectedFlightID
                        ) {
                            HapticManager.selectionChanged()
                            showAllFlights = false
                            appState.selectFlight(firstFlight)
                            showFlightDetail = true
                        }
                    }

                    // "+X more" chip that expands
                    Menu {
                        ForEach(appState.flights.dropFirst()) { flight in
                            Button(action: {
                                HapticManager.selectionChanged()
                                showAllFlights = false
                                appState.selectFlight(flight)
                                showFlightDetail = true
                            }) {
                                Text(flight.routeLabel)
                            }
                        }
                    } label: {
                        Text("+\(appState.flights.count - 1) more")
                            .font(AppFont.title(14))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(
                                Capsule()
                                    .fill(Color.white.opacity(0.9))
                            )
                            .overlay(
                                Capsule()
                                    .stroke(AppTheme.border, lineWidth: 1)
                            )
                            .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 3)
                    }
                } else {
                    // Show all chips when 2 or fewer
                    ForEach(appState.flights) { flight in
                        FlightChip(
                            flight: flight,
                            isSelected: flight.id == appState.selectedFlightID && !showAllFlights
                        ) {
                            HapticManager.selectionChanged()
                            showAllFlights = false
                            appState.selectFlight(flight)
                            showFlightDetail = true
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private var addFlightButton: some View {
        Button(action: {
            HapticManager.tap()
            // Reset trip input for new flight
            appState.tripInput = TripInput.defaults()
            showAddFlightSheet = true
        }) {
            HStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .semibold))
                Text("Add Flight")
                    .font(AppFont.title(16))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.accent, AppTheme.accent.opacity(0.85)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .shadow(color: AppTheme.accent.opacity(0.35), radius: 12, x: 0, y: 6)
        }
    }
}

struct StatBadge: View {
    let value: String
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            Text(value)
                .font(AppFont.title(14))
                .foregroundStyle(.white)
            Text(label)
                .font(AppFont.body(12))
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.15))
        )
    }
}

struct FlightChip: View {
    let flight: Flight
    let isSelected: Bool
    let onTap: () -> Void

    private var statusColor: Color {
        if flight.isPast {
            return .gray
        } else if flight.isActive {
            return .green
        } else {
            return AppTheme.accent
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                // Status dot
                Circle()
                    .fill(statusColor)
                    .frame(width: 6, height: 6)

                Text(flight.origin.id)
                    .font(AppFont.title(14))
                Image(systemName: flight.isReturn ? "arrow.left.arrow.right" : "arrow.right")
                    .font(.system(size: 10, weight: .semibold))
                Text(flight.destination.id)
                    .font(AppFont.title(14))
            }
            .foregroundStyle(isSelected ? .white : AppTheme.ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                Capsule()
                    .fill(isSelected ? AppTheme.accent : Color.white.opacity(0.9))
            )
            .overlay(
                Capsule()
                    .stroke(isSelected ? Color.clear : AppTheme.border, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 3)
        }
    }
}

struct AddFlightSheet: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    var onAdd: (Flight) -> Void

    enum Step: Int, CaseIterable {
        case route = 0
        case timing = 1
        case preferences = 2

        var title: String {
            switch self {
            case .route: return "Where are you flying?"
            case .timing: return "When's your flight?"
            case .preferences: return "Fine-tune your plan"
            }
        }

        var subtitle: String {
            switch self {
            case .route: return "Select your departure and arrival airports"
            case .timing: return "Enter your flight schedule"
            case .preferences: return "Optional settings for a personalized plan"
            }
        }
    }

    @State private var currentStep: Step = .route
    @State private var showFromSearch = false
    @State private var showToSearch = false
    @StateObject private var locationManager = LocationManager()

    // Flight duration state
    @State private var flightDurationHours: Int = 8

    // Return flight state
    @State private var isReturnFlight = false
    @State private var returnDeparture: Date = Date().addingTimeInterval(7 * 24 * 3600)
    @State private var returnDurationHours: Int = 8

    private var canProceed: Bool {
        switch currentStep {
        case .route:
            return !appState.tripInput.fromAirportCode.isEmpty && !appState.tripInput.toAirportCode.isEmpty
        case .timing:
            return flightDurationHours > 0
        case .preferences:
            return true
        }
    }

    var body: some View {
        ZStack {
            AppBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Progress indicator
                progressIndicator
                    .padding(.top, 8)
                    .padding(.bottom, 20)

                // Step content
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        // Header
                        VStack(alignment: .leading, spacing: 6) {
                            Text(currentStep.title)
                                .font(AppFont.display(24))
                                .foregroundStyle(AppTheme.ink)
                            Text(currentStep.subtitle)
                                .font(AppFont.body(15))
                                .foregroundStyle(AppTheme.slate)
                        }

                        // Step card
                        stepContent
                            .transition(.asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity),
                                removal: .move(edge: .leading).combined(with: .opacity)
                            ))
                            .id(currentStep)
                    }
                    .padding(.horizontal, 20)
                }
                .scrollIndicators(.hidden)

                // Bottom buttons
                bottomButtons
                    .padding(20)
                    .background(
                        Rectangle()
                            .fill(.ultraThinMaterial)
                            .ignoresSafeArea()
                    )
            }
        }
        .navigationTitle("New Flight")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .preferredColorScheme(.light)
        .onChange(of: locationManager.location) { _, newLocation in
            if let location = newLocation,
               let nearestAirport = AirportDatabase.shared.nearestAirport(to: location.coordinate) {
                HapticManager.success()
                appState.tripInput.fromAirportCode = nearestAirport.id
            }
        }
        .sheet(isPresented: $showFromSearch) {
            AirportSearchSheet(selectedCode: $appState.tripInput.fromAirportCode)
        }
        .sheet(isPresented: $showToSearch) {
            AirportSearchSheet(selectedCode: $appState.tripInput.toAirportCode)
        }
    }

    private var progressIndicator: some View {
        HStack(spacing: 8) {
            ForEach(Step.allCases, id: \.rawValue) { step in
                Capsule()
                    .fill(step.rawValue <= currentStep.rawValue ? AppTheme.accent : AppTheme.border)
                    .frame(height: 4)
                    .animation(.easeInOut(duration: 0.3), value: currentStep)
            }
        }
        .padding(.horizontal, 20)
    }

    @ViewBuilder
    private var stepContent: some View {
        switch currentStep {
        case .route:
            routeStep
        case .timing:
            timingStep
        case .preferences:
            preferencesStep
        }
    }

    private var routeStep: some View {
        VStack(spacing: 16) {
            // From airport
            VStack(alignment: .leading, spacing: 8) {
                Text("From")
                    .font(AppFont.title(14))
                    .foregroundStyle(AppTheme.slate)

                Button(action: {
                    HapticManager.lightTap()
                    showFromSearch = true
                }) {
                    HStack {
                        if appState.tripInput.fromAirportCode.isEmpty {
                            Text("Select airport")
                                .foregroundStyle(AppTheme.slate)
                        } else {
                            let airport = AirportDatabase.shared.airport(for: appState.tripInput.fromAirportCode)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(appState.tripInput.fromAirportCode)
                                    .font(AppFont.display(20))
                                    .foregroundStyle(AppTheme.ink)
                                if let airport {
                                    Text(airport.city)
                                        .font(AppFont.body(14))
                                        .foregroundStyle(AppTheme.slate)
                                }
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(AppTheme.slate)
                    }
                    .padding(16)
                    .background(AppTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppTheme.border, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            // GPS button
            Button(action: {
                HapticManager.tap()
                locationManager.requestLocation()
            }) {
                HStack(spacing: 8) {
                    if locationManager.isLocating {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "location.fill")
                    }
                    Text("Use current location")
                        .font(AppFont.body(14))
                }
                .foregroundStyle(AppTheme.accent)
            }
            .disabled(locationManager.isLocating)

            // Swap button
            HStack {
                Spacer()
                Button(action: {
                    HapticManager.softTap()
                    let temp = appState.tripInput.fromAirportCode
                    appState.tripInput.fromAirportCode = appState.tripInput.toAirportCode
                    appState.tripInput.toAirportCode = temp
                }) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(AppTheme.accent)
                        .padding(12)
                        .background(AppTheme.accent.opacity(0.1))
                        .clipShape(Circle())
                }
                Spacer()
            }

            // To airport
            VStack(alignment: .leading, spacing: 8) {
                Text("To")
                    .font(AppFont.title(14))
                    .foregroundStyle(AppTheme.slate)

                Button(action: {
                    HapticManager.lightTap()
                    showToSearch = true
                }) {
                    HStack {
                        if appState.tripInput.toAirportCode.isEmpty {
                            Text("Select airport")
                                .foregroundStyle(AppTheme.slate)
                        } else {
                            let airport = AirportDatabase.shared.airport(for: appState.tripInput.toAirportCode)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(appState.tripInput.toAirportCode)
                                    .font(AppFont.display(20))
                                    .foregroundStyle(AppTheme.ink)
                                if let airport {
                                    Text(airport.city)
                                        .font(AppFont.body(14))
                                        .foregroundStyle(AppTheme.slate)
                                }
                            }
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(AppTheme.slate)
                    }
                    .padding(16)
                    .background(AppTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppTheme.border, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .cardStyle()
    }

    private var timingStep: some View {
        VStack(spacing: 20) {
            // Departure
            VStack(alignment: .leading, spacing: 8) {
                Text("Departure")
                    .font(AppFont.title(14))
                    .foregroundStyle(AppTheme.slate)

                DatePicker("", selection: $appState.tripInput.departure, displayedComponents: [.date, .hourAndMinute])
                    .datePickerStyle(.graphical)
                    .labelsHidden()
            }
            .padding(16)
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )

            // Flight duration
            VStack(alignment: .leading, spacing: 12) {
                Text("Flight duration")
                    .font(AppFont.title(14))
                    .foregroundStyle(AppTheme.slate)

                HStack {
                    Text("\(flightDurationHours) hours")
                        .font(AppFont.display(24))
                        .foregroundStyle(AppTheme.ink)
                    Spacer()
                    Stepper("", value: $flightDurationHours, in: 1...24)
                        .labelsHidden()
                }
            }
            .padding(16)
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
            .onChange(of: flightDurationHours) { _, newValue in
                appState.tripInput.arrival = appState.tripInput.departure.addingTimeInterval(Double(newValue) * 3600)
            }
            .onChange(of: appState.tripInput.departure) { _, newValue in
                appState.tripInput.arrival = newValue.addingTimeInterval(Double(flightDurationHours) * 3600)
            }
        }
    }

    @State private var showHabitFields = false

    private var preferencesStep: some View {
        VStack(spacing: 16) {
            // Stay length
            VStack(alignment: .leading, spacing: 12) {
                Text("Trip length")
                    .font(AppFont.title(14))
                    .foregroundStyle(AppTheme.slate)

                HStack {
                    Text("\(appState.tripInput.stayLengthDays) days")
                        .font(AppFont.display(24))
                        .foregroundStyle(AppTheme.ink)
                    Spacer()
                    Stepper("", value: $appState.tripInput.stayLengthDays, in: 1...30)
                        .labelsHidden()
                }
            }
            .padding(16)
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )

            // Return flight toggle
            VStack(spacing: 12) {
                Toggle(isOn: $isReturnFlight) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Return flight")
                            .font(AppFont.title(15))
                            .foregroundStyle(AppTheme.ink)
                        Text("Add your return journey")
                            .font(AppFont.body(13))
                            .foregroundStyle(AppTheme.slate)
                    }
                }
                .tint(AppTheme.accent)
                .onChange(of: isReturnFlight) { _, isReturn in
                    if isReturn {
                        // Initialize return date based on outbound arrival + stay length
                        let stayDays = Double(appState.tripInput.stayLengthDays)
                        returnDeparture = appState.tripInput.arrival.addingTimeInterval(stayDays * 24 * 3600)
                        returnDurationHours = flightDurationHours
                    }
                }

                if isReturnFlight {
                    Divider()

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Return departure")
                            .font(AppFont.body(14))
                            .foregroundStyle(AppTheme.slate)
                        DatePicker("", selection: $returnDeparture, displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden()
                    }

                    HStack {
                        Text("Return duration")
                            .font(AppFont.body(14))
                            .foregroundStyle(AppTheme.slate)
                        Spacer()
                        Stepper("\(returnDurationHours)h", value: $returnDurationHours, in: 1...24)
                    }
                }
            }
            .padding(16)
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )

            // Sleep habits toggle
            VStack(spacing: 12) {
                Toggle(isOn: $showHabitFields) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Add sleep schedule")
                            .font(AppFont.title(15))
                            .foregroundStyle(AppTheme.ink)
                        Text("For a more personalized plan")
                            .font(AppFont.body(13))
                            .foregroundStyle(AppTheme.slate)
                    }
                }
                .tint(AppTheme.accent)

                if showHabitFields {
                    Divider()

                    HStack {
                        Text("Bedtime")
                            .font(AppFont.body(14))
                            .foregroundStyle(AppTheme.slate)
                        Spacer()
                        DatePicker("", selection: Binding(get: {
                            dateFromComponents(appState.tripInput.habitBedtime) ?? Calendar.current.date(bySettingHour: 23, minute: 0, second: 0, of: Date())!
                        }, set: { newValue in
                            appState.tripInput.habitBedtime = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                        }), displayedComponents: [.hourAndMinute])
                        .labelsHidden()
                    }

                    HStack {
                        Text("Wake time")
                            .font(AppFont.body(14))
                            .foregroundStyle(AppTheme.slate)
                        Spacer()
                        DatePicker("", selection: Binding(get: {
                            dateFromComponents(appState.tripInput.habitWake) ?? Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date())!
                        }, set: { newValue in
                            appState.tripInput.habitWake = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                        }), displayedComponents: [.hourAndMinute])
                        .labelsHidden()
                    }
                }
            }
            .padding(16)
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )

            // Pre-trip adjustment
            Toggle(isOn: $appState.tripInput.preTripAdjustment) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pre-trip adjustment")
                        .font(AppFont.title(15))
                        .foregroundStyle(AppTheme.ink)
                    Text("Start adjusting before you fly")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppTheme.slate)
                }
            }
            .tint(AppTheme.accent)
            .padding(16)
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
        }
    }

    private var bottomButtons: some View {
        HStack(spacing: 12) {
            if currentStep != .route {
                Button(action: {
                    HapticManager.lightTap()
                    withAnimation(.easeInOut(duration: 0.3)) {
                        currentStep = Step(rawValue: currentStep.rawValue - 1) ?? .route
                    }
                }) {
                    Text("Back")
                        .font(AppFont.title(16))
                        .foregroundStyle(AppTheme.ink)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(AppTheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                }
            }

            Button(action: {
                HapticManager.tap()
                if currentStep == .preferences {
                    // Submit - calculate return arrival from duration
                    let returnArrival = returnDeparture.addingTimeInterval(Double(returnDurationHours) * 3600)
                    if let flight = appState.addFlight(
                        from: appState.tripInput,
                        isReturn: isReturnFlight,
                        returnDeparture: isReturnFlight ? returnDeparture : nil,
                        returnArrival: isReturnFlight ? returnArrival : nil
                    ) {
                        HapticManager.success()
                        onAdd(flight)
                    }
                } else {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        currentStep = Step(rawValue: currentStep.rawValue + 1) ?? .preferences
                    }
                }
            }) {
                Text(currentStep == .preferences ? "Add Flight" : "Next")
                    .font(AppFont.title(16))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(canProceed ? AppTheme.accent : AppTheme.slate.opacity(0.3))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .disabled(!canProceed)
        }
    }

    private func dateFromComponents(_ components: DateComponents?) -> Date? {
        guard let components else { return nil }
        return Calendar.current.date(from: components)
    }
}


// MARK: - Edit Flight Sheet

struct EditFlightSheet: View {
    let flight: Flight
    var onSave: (Flight) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var fromAirportCode: String
    @State private var toAirportCode: String
    @State private var departure: Date
    @State private var durationHours: Int
    @State private var stayLengthDays: Int
    @State private var isReturnFlight: Bool
    @State private var returnDeparture: Date
    @State private var returnDurationHours: Int

    @State private var showFromSearch = false
    @State private var showToSearch = false

    init(flight: Flight, onSave: @escaping (Flight) -> Void) {
        self.flight = flight
        self.onSave = onSave
        _fromAirportCode = State(initialValue: flight.origin.id)
        _toAirportCode = State(initialValue: flight.destination.id)
        _departure = State(initialValue: flight.departure)
        _durationHours = State(initialValue: max(1, Int(flight.durationHours.rounded())))
        _stayLengthDays = State(initialValue: flight.stayLengthDays)
        _isReturnFlight = State(initialValue: flight.isReturn)
        _returnDeparture = State(initialValue: flight.returnDeparture ?? flight.arrival.addingTimeInterval(7 * 24 * 3600))
        _returnDurationHours = State(initialValue: max(1, Int((flight.returnDurationHours ?? 8).rounded())))
    }

    private var canSave: Bool {
        !fromAirportCode.isEmpty &&
        !toAirportCode.isEmpty &&
        durationHours > 0
    }

    var body: some View {
        ZStack {
            AppBackground()
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    // Route section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Route")
                            .font(AppFont.title(17))
                            .foregroundStyle(AppTheme.ink)

                        // From airport
                        VStack(alignment: .leading, spacing: 8) {
                            Text("From")
                                .font(AppFont.body(14))
                                .foregroundStyle(AppTheme.slate)

                            Button(action: { showFromSearch = true }) {
                                airportButton(code: fromAirportCode)
                            }
                            .buttonStyle(.plain)
                        }

                        // Swap button
                        HStack {
                            Spacer()
                            Button(action: {
                                HapticManager.softTap()
                                let temp = fromAirportCode
                                fromAirportCode = toAirportCode
                                toAirportCode = temp
                            }) {
                                Image(systemName: "arrow.up.arrow.down")
                                    .font(.system(size: 18, weight: .medium))
                                    .foregroundStyle(AppTheme.accent)
                                    .padding(12)
                                    .background(AppTheme.accent.opacity(0.1))
                                    .clipShape(Circle())
                            }
                            Spacer()
                        }

                        // To airport
                        VStack(alignment: .leading, spacing: 8) {
                            Text("To")
                                .font(AppFont.body(14))
                                .foregroundStyle(AppTheme.slate)

                            Button(action: { showToSearch = true }) {
                                airportButton(code: toAirportCode)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .cardStyle()

                    // Timing section
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Outbound Flight")
                            .font(AppFont.title(17))
                            .foregroundStyle(AppTheme.ink)

                        HStack {
                            Text("Departure")
                                .font(AppFont.body(14))
                                .foregroundStyle(AppTheme.slate)
                            Spacer()
                            DatePicker("", selection: $departure, displayedComponents: [.date, .hourAndMinute])
                                .labelsHidden()
                        }

                        HStack {
                            Text("Duration")
                                .font(AppFont.body(14))
                                .foregroundStyle(AppTheme.slate)
                            Spacer()
                            Stepper("\(durationHours) hours", value: $durationHours, in: 1...24)
                        }
                    }
                    .cardStyle()

                    // Return flight section
                    VStack(alignment: .leading, spacing: 16) {
                        Toggle(isOn: $isReturnFlight) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Return flight")
                                    .font(AppFont.title(15))
                                    .foregroundStyle(AppTheme.ink)
                                Text("Include return journey")
                                    .font(AppFont.body(13))
                                    .foregroundStyle(AppTheme.slate)
                            }
                        }
                        .tint(AppTheme.accent)

                        if isReturnFlight {
                            Divider()

                            HStack {
                                Text("Return departure")
                                    .font(AppFont.body(14))
                                    .foregroundStyle(AppTheme.slate)
                                Spacer()
                                DatePicker("", selection: $returnDeparture, displayedComponents: [.date, .hourAndMinute])
                                    .labelsHidden()
                            }

                            HStack {
                                Text("Return duration")
                                    .font(AppFont.body(14))
                                    .foregroundStyle(AppTheme.slate)
                                Spacer()
                                Stepper("\(returnDurationHours)h", value: $returnDurationHours, in: 1...24)
                            }
                        }
                    }
                    .cardStyle()

                    // Stay length
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Trip length")
                            .font(AppFont.title(14))
                            .foregroundStyle(AppTheme.slate)

                        HStack {
                            Text("\(stayLengthDays) days")
                                .font(AppFont.display(24))
                                .foregroundStyle(AppTheme.ink)
                            Spacer()
                            Stepper("", value: $stayLengthDays, in: 1...30)
                                .labelsHidden()
                        }
                    }
                    .cardStyle()

                    // Save button
                    Button(action: saveChanges) {
                        Text("Save Changes")
                            .font(AppFont.title(16))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(canSave ? AppTheme.accent : AppTheme.slate.opacity(0.3))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .disabled(!canSave)
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle("Edit Flight")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: $showFromSearch) {
            AirportSearchSheet(selectedCode: $fromAirportCode)
        }
        .sheet(isPresented: $showToSearch) {
            AirportSearchSheet(selectedCode: $toAirportCode)
        }
    }

    private func airportButton(code: String) -> some View {
        HStack {
            if code.isEmpty {
                Text("Select airport")
                    .foregroundStyle(AppTheme.slate)
            } else {
                let airport = AirportDatabase.shared.airport(for: code)
                VStack(alignment: .leading, spacing: 2) {
                    Text(code)
                        .font(AppFont.display(20))
                        .foregroundStyle(AppTheme.ink)
                    if let airport {
                        Text(airport.city)
                            .font(AppFont.body(14))
                            .foregroundStyle(AppTheme.slate)
                    }
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .foregroundStyle(AppTheme.slate)
        }
        .padding(16)
        .background(AppTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }

    private func saveChanges() {
        guard let origin = AirportDatabase.shared.airport(for: fromAirportCode),
              let destination = AirportDatabase.shared.airport(for: toAirportCode) else {
            return
        }

        let arrival = departure.addingTimeInterval(Double(durationHours) * 3600)
        let returnArrival = returnDeparture.addingTimeInterval(Double(returnDurationHours) * 3600)

        let updatedFlight = Flight(
            id: flight.id,
            origin: origin,
            destination: destination,
            departure: departure,
            arrival: arrival,
            stayLengthDays: stayLengthDays,
            isReturn: isReturnFlight,
            returnDeparture: isReturnFlight ? returnDeparture : nil,
            returnArrival: isReturnFlight ? returnArrival : nil
        )

        HapticManager.success()
        onSave(updatedFlight)
        dismiss()
    }
}

#Preview {
    GlobeHomeView()
        .environmentObject(AppState())
}
