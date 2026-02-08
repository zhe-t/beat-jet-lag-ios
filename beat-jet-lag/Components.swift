import SwiftUI
import CoreLocation
internal import Combine

class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()

    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isLocating = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        authorizationStatus = manager.authorizationStatus
    }

    func requestLocation() {
        isLocating = true
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.requestLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        location = locations.first
        isLocating = false
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isLocating = false
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            manager.requestLocation()
        } else {
            isLocating = false
        }
    }
}

struct PlanEntryRow: View {
    var entry: PlanEntry

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: entry.iconName)
                .font(.title3)
                .foregroundStyle(AppTheme.accent)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.title)
                    .font(AppFont.title(16))
                    .foregroundStyle(AppTheme.ink)
                Text(entry.timeRange)
                    .font(AppFont.body(14))
                    .foregroundStyle(AppTheme.slate)
            }
        }
        .padding(.vertical, 8)
    }
}

struct PlanDaySection: View {
    var day: PlanDay

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(TimeFormatters.dayLabel.string(from: day.date))
                .font(AppFont.title(18))
                .foregroundStyle(AppTheme.ink)

            ForEach(day.entries) { entry in
                PlanEntryRow(entry: entry)
                if entry.id != day.entries.last?.id {
                    Divider().opacity(0.3)
                }
            }
        }
        .cardStyle()
    }
}

struct ReminderPreviewList: View {
    var reminders: [ReminderPreview]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(reminders) { reminder in
                HStack(spacing: 12) {
                    Image(systemName: "bell")
                        .foregroundStyle(AppTheme.accent)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(reminder.time)
                            .font(AppFont.body(13))
                            .foregroundStyle(AppTheme.slate)
                        Text(reminder.message)
                            .font(AppFont.title(15))
                            .foregroundStyle(AppTheme.ink)
                    }
                }
                if reminder.id != reminders.last?.id {
                    Divider().opacity(0.3)
                }
            }
        }
    }
}

struct TripInputForm: View {
    @Binding var tripInput: TripInput
    @State private var showHabit = false
    @State private var showFromAirportSearch = false
    @State private var showToAirportSearch = false
    @StateObject private var locationManager = LocationManager()

    var body: some View {
        VStack(spacing: 16) {
            InputSectionCard(title: "Route") {
                VStack(spacing: 12) {
                    HStack(spacing: 10) {
                        // From airport field
                        Button(action: {
                            HapticManager.lightTap()
                            showFromAirportSearch = true
                        }) {
                            FieldContainer {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("From")
                                            .font(AppFont.body(11))
                                            .foregroundStyle(AppTheme.slate)
                                        Text(tripInput.fromAirportCode.isEmpty ? "Select" : tripInput.fromAirportCode)
                                            .font(AppFont.title(16))
                                            .foregroundStyle(tripInput.fromAirportCode.isEmpty ? AppTheme.slate : AppTheme.ink)
                                    }
                                    Spacer()
                                    Button(action: {
                                        HapticManager.tap()
                                        locationManager.requestLocation()
                                    }) {
                                        if locationManager.isLocating {
                                            ProgressView()
                                                .scaleEffect(0.8)
                                        } else {
                                            Image(systemName: "location.fill")
                                                .font(.system(size: 16))
                                                .foregroundStyle(AppTheme.accent)
                                        }
                                    }
                                    .disabled(locationManager.isLocating)
                                }
                            }
                        }
                        .buttonStyle(.plain)

                        // Swap button
                        Button(action: {
                            HapticManager.softTap()
                            let temp = tripInput.fromAirportCode
                            tripInput.fromAirportCode = tripInput.toAirportCode
                            tripInput.toAirportCode = temp
                        }) {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(AppTheme.accent)
                                .padding(8)
                                .background(AppTheme.accent.opacity(0.1))
                                .clipShape(Circle())
                        }

                        // To airport field
                        Button(action: {
                            HapticManager.lightTap()
                            showToAirportSearch = true
                        }) {
                            FieldContainer {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("To")
                                        .font(AppFont.body(11))
                                        .foregroundStyle(AppTheme.slate)
                                    Text(tripInput.toAirportCode.isEmpty ? "Select" : tripInput.toAirportCode)
                                        .font(AppFont.title(16))
                                        .foregroundStyle(tripInput.toAirportCode.isEmpty ? AppTheme.slate : AppTheme.ink)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            QuickRouteButton(title: "LHR → JFK") {
                                tripInput.fromAirportCode = "LHR"
                                tripInput.toAirportCode = "JFK"
                            }
                            QuickRouteButton(title: "LHR → SIN") {
                                tripInput.fromAirportCode = "LHR"
                                tripInput.toAirportCode = "SIN"
                            }
                            QuickRouteButton(title: "LHR → NRT") {
                                tripInput.fromAirportCode = "LHR"
                                tripInput.toAirportCode = "NRT"
                            }
                        }
                    }
                }
            }
            .onChange(of: locationManager.location) { _, newLocation in
                if let location = newLocation,
                   let nearestAirport = AirportDatabase.shared.nearestAirport(to: location.coordinate) {
                    HapticManager.success()
                    tripInput.fromAirportCode = nearestAirport.id
                }
            }
            .sheet(isPresented: $showFromAirportSearch) {
                AirportSearchSheet(selectedCode: $tripInput.fromAirportCode)
            }
            .sheet(isPresented: $showToAirportSearch) {
                AirportSearchSheet(selectedCode: $tripInput.toAirportCode)
            }

            InputSectionCard(title: "Flight Timing") {
                VStack(spacing: 12) {
                        FieldContainer {
                            LabeledContent("Departure") {
                                DatePicker("", selection: $tripInput.departure, displayedComponents: [.date, .hourAndMinute])
                                    .labelsHidden()
                                    .datePickerStyle(.compact)
                            }
                            .font(AppFont.body(14))
                            .foregroundStyle(AppTheme.slate)
                        }
                        FieldContainer {
                            LabeledContent("Arrival") {
                                DatePicker("", selection: $tripInput.arrival, displayedComponents: [.date, .hourAndMinute])
                                    .labelsHidden()
                                    .datePickerStyle(.compact)
                            }
                            .font(AppFont.body(14))
                            .foregroundStyle(AppTheme.slate)
                        }
                }
            }

            InputSectionCard(title: "Preferences") {
                VStack(spacing: 12) {
                    Stepper("Stay length: \(tripInput.stayLengthDays) days", value: $tripInput.stayLengthDays, in: 1...30)
                        .font(AppFont.body(15))

                    Toggle("Add sleep habits", isOn: $showHabit)
                        .font(AppFont.body(15))

                    if showHabit {
                        FieldContainer {
                            LabeledContent("Bedtime") {
                                DatePicker("", selection: Binding(get: {
                                    dateFromComponents(tripInput.habitBedtime) ?? Date()
                                }, set: { newValue in
                                    tripInput.habitBedtime = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                                }), displayedComponents: [.hourAndMinute])
                                .labelsHidden()
                                .datePickerStyle(.compact)
                            }
                            .font(AppFont.body(14))
                            .foregroundStyle(AppTheme.slate)
                        }
                        FieldContainer {
                            LabeledContent("Wake time") {
                                DatePicker("", selection: Binding(get: {
                                    dateFromComponents(tripInput.habitWake) ?? Date()
                                }, set: { newValue in
                                    tripInput.habitWake = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                                }), displayedComponents: [.hourAndMinute])
                                .labelsHidden()
                                .datePickerStyle(.compact)
                            }
                            .font(AppFont.body(14))
                            .foregroundStyle(AppTheme.slate)
                        }
                    }

                    Toggle("Pre-trip adjustment", isOn: $tripInput.preTripAdjustment)
                        .font(AppFont.body(15))
                }
            }
        }
        .onAppear {
            showHabit = tripInput.habitBedtime != nil || tripInput.habitWake != nil
        }
    }

    private func dateFromComponents(_ components: DateComponents?) -> Date? {
        guard let components else { return nil }
        return Calendar.current.date(from: components)
    }
}

struct QuickRouteButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: {
            HapticManager.lightTap()
            action()
        }) {
            Text(title)
                .font(AppFont.body(12))
                .foregroundStyle(AppTheme.accent)
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(AppTheme.field)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(AppTheme.accent.opacity(0.25), lineWidth: 1)
                )
        }
    }
}

struct InputSectionCard<Content: View>: View {
    var title: String
    var content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(AppFont.title(16))
                .foregroundStyle(AppTheme.ink)
            content
        }
        .cardStyle()
    }
}

struct FieldContainer<Content: View>: View {
    var content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.field)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppTheme.fieldBorder, lineWidth: 1)
            )
    }
}

// MARK: - Recent Airports Manager

final class RecentAirportsManager {
    static let shared = RecentAirportsManager()
    private let key = "recentAirportCodes"
    private let maxRecents = 6

    private init() {}

    var recentCodes: [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    var recentAirports: [Airport] {
        recentCodes.compactMap { AirportDatabase.shared.airport(for: $0) }
    }

    func addRecent(_ code: String) {
        var codes = recentCodes.filter { $0 != code }
        codes.insert(code, at: 0)
        if codes.count > maxRecents {
            codes = Array(codes.prefix(maxRecents))
        }
        UserDefaults.standard.set(codes, forKey: key)
    }

    func addRecents(from flight: Flight) {
        addRecent(flight.destination.id)
        addRecent(flight.origin.id)
    }
}

struct AirportSearchSheet: View {
    @Binding var selectedCode: String
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @FocusState private var isSearchFocused: Bool

    private var recentAirports: [Airport] {
        RecentAirportsManager.shared.recentAirports
    }

    private var filteredAirports: [Airport] {
        let results = AirportDatabase.shared.search(query: searchText)
        if searchText.isEmpty {
            // When not searching, exclude recents from main list (they're shown separately)
            let recentCodes = Set(RecentAirportsManager.shared.recentCodes)
            return results.filter { !recentCodes.contains($0.id) }
        }
        return results
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(AppTheme.slate)

                    TextField("Search airports...", text: $searchText)
                        .font(AppFont.body(16))
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .focused($isSearchFocused)

                    if !searchText.isEmpty {
                        Button(action: {
                            searchText = ""
                        }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(AppTheme.slate)
                        }
                    }
                }
                .padding(14)
                .background(AppTheme.field)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // Results list
                List {
                    // Recent airports section (only when not searching)
                    if searchText.isEmpty && !recentAirports.isEmpty {
                        Section {
                            ForEach(recentAirports) { airport in
                                Button(action: {
                                    HapticManager.selectionChanged()
                                    selectedCode = airport.id
                                    dismiss()
                                }) {
                                    AirportRow(airport: airport, isSelected: airport.id == selectedCode)
                                }
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                .listRowSeparator(.hidden)
                                .listRowBackground(Color.clear)
                            }
                        } header: {
                            Text("Recent")
                                .font(AppFont.title(13))
                                .foregroundStyle(AppTheme.slate)
                                .textCase(nil)
                        }
                    }

                    // All airports section
                    Section {
                        ForEach(filteredAirports) { airport in
                            Button(action: {
                                HapticManager.selectionChanged()
                                selectedCode = airport.id
                                dismiss()
                            }) {
                                AirportRow(airport: airport, isSelected: airport.id == selectedCode)
                            }
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                        }
                    } header: {
                        if searchText.isEmpty && !recentAirports.isEmpty {
                            Text("All Airports")
                                .font(AppFont.title(13))
                                .foregroundStyle(AppTheme.slate)
                                .textCase(nil)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
            .background(AppBackground())
            .navigationTitle("Select Airport")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            isSearchFocused = true
        }
        .preferredColorScheme(.light)
    }
}

struct AirportRow: View {
    let airport: Airport
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 14) {
            // Airport code badge
            Text(airport.id)
                .font(AppFont.display(18))
                .foregroundStyle(.white)
                .frame(width: 56, height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isSelected ? AppTheme.accent : AppTheme.slate)
                )

            // Airport details
            VStack(alignment: .leading, spacing: 3) {
                Text(airport.city)
                    .font(AppFont.title(16))
                    .foregroundStyle(AppTheme.ink)

                Text(airport.name)
                    .font(AppFont.body(13))
                    .foregroundStyle(AppTheme.slate)
                    .lineLimit(1)
            }

            Spacer()

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(AppTheme.accent)
                    .font(.system(size: 20))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isSelected ? AppTheme.accent.opacity(0.1) : AppTheme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isSelected ? AppTheme.accent.opacity(0.3) : AppTheme.border, lineWidth: 1)
        )
    }
}
