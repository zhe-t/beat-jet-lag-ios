import SwiftUI

struct CardsHomeView: View {
    @EnvironmentObject private var appState: AppState
    @State private var showTripEditor = false
    @State private var showPlanDetails = false
    @State private var showSetupSheet = false
    @State private var appear = false

    var body: some View {
        Group {
            if appState.hasCompletedSetup {
                ScrollView {
                    VStack(spacing: 16) {
                        valuePropCard
                            .staggeredAppear(index: 0, appear: appear)
                        tripCard
                            .staggeredAppear(index: 1, appear: appear)
                        planCard
                            .staggeredAppear(index: 2, appear: appear)
                        remindersCard
                            .staggeredAppear(index: 3, appear: appear)
                        summaryCard
                            .staggeredAppear(index: 4, appear: appear)
                    }
                    .padding(16)
                }
                .scrollIndicators(.hidden)
            } else {
                IntroHomeView {
                    showSetupSheet = true
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) {
                appear = true
            }
        }
        .sheet(isPresented: $showTripEditor) {
            NavigationStack {
                TripEditSheet(onSave: {
                    showTripEditor = false
                    Task { await appState.generatePlan() }
                })
            }
        }
        .sheet(isPresented: $showSetupSheet) {
            NavigationStack {
                SetupFlightSheet(onGenerate: {
                    showSetupSheet = false
                    appState.hasCompletedSetup = true
                    Task { await appState.generatePlan() }
                })
            }
        }
        .sheet(isPresented: $showPlanDetails) {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 16) {
                        if let plan = appState.plan {
                            ForEach(plan.days) { day in
                                PlanDaySection(day: day)
                            }
                        }
                    }
                    .padding(16)
                }
                .navigationTitle("Plan Details")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showPlanDetails = false }
                    }
                }
            }
        }
    }

    private var valuePropCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Beat Jet Lag")
                        .font(AppFont.display(28))
                        .foregroundStyle(AppTheme.ink)
                    Text("Plan your sleep and light in under a minute.")
                        .font(AppFont.body(15))
                        .foregroundStyle(AppTheme.slate)
                }
                Spacer()
                Image(systemName: "airplane")
                    .font(.title2)
                    .foregroundStyle(AppTheme.accent)
                    .padding(10)
                    .background(AppTheme.accent.opacity(0.12))
                    .clipShape(Circle())
            }

            HStack(spacing: 12) {
                PrimaryButton(title: "Start Planning") {
                    showTripEditor = true
                }
                SecondaryButton(title: "View Plan") {
                    Task { await appState.generatePlan() }
                }
            }
        }
        .cardStyle()
    }

    private var tripCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Trip Details")
                    .font(AppFont.title(17))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                Button("Edit") { showTripEditor = true }
                    .font(AppFont.body(14))
                    .foregroundStyle(AppTheme.accent)
            }

            HStack(spacing: 12) {
                TripChip(title: appState.tripInput.fromAirportCode)
                Image(systemName: "arrow.right")
                    .foregroundStyle(AppTheme.slate)
                TripChip(title: appState.tripInput.toAirportCode)
            }

            VStack(alignment: .leading, spacing: 6) {
                Label(TimeFormatters.dayLabel.string(from: appState.tripInput.departure), systemImage: "calendar")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppTheme.slate)
                Label("Stay: \(appState.tripInput.stayLengthDays) days", systemImage: "bag")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppTheme.slate)
            }
        }
        .cardStyle()
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Plan Preview")
                    .font(AppFont.title(17))
                    .foregroundStyle(AppTheme.ink)
                Spacer()
                if appState.plan != nil {
                    Button("Full plan") { showPlanDetails = true }
                        .font(AppFont.body(14))
                        .foregroundStyle(AppTheme.accent)
                }
            }

            if appState.isGenerating {
                ProgressView("Generating plan…")
                    .tint(AppTheme.accent)
            } else if let plan = appState.plan {
                if let day = plan.days.first {
                    PlanEntryRow(entry: day.entries.first ?? PlanEntry(title: "Flight plan ready", timeRange: "View full details", type: .flight, iconName: PlanEntryType.flight.iconName))
                }
                if !plan.highlights.isEmpty {
                    HighlightsRow(highlights: Array(plan.highlights.prefix(3)))
                }
                SecondaryButton(title: "Regenerate") {
                    Task { await appState.generatePlan() }
                }
            } else {
                Text("Generate a plan to see sleep and light guidance.")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppTheme.slate)
                PrimaryButton(title: "Generate Plan") {
                    Task { await appState.generatePlan() }
                }
            }
        }
        .cardStyle()
    }

    private var remindersCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Reminders")
                .font(AppFont.title(17))
                .foregroundStyle(AppTheme.ink)

            Toggle("Enable reminders", isOn: $appState.remindersEnabled)
                .toggleStyle(SwitchToggleStyle(tint: AppTheme.accent))

            if appState.remindersEnabled {
                ReminderPreviewList(reminders: appState.reminders)
            } else {
                Text("Preview reminders here once enabled.")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppTheme.slate)
            }
        }
        .cardStyle()
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Post-Trip")
                .font(AppFont.title(17))
                .foregroundStyle(AppTheme.ink)
            Text("Your adaptation is ~90% complete. Ready for the next trip?")
                .font(AppFont.body(14))
                .foregroundStyle(AppTheme.slate)
            PrimaryButton(title: "Plan another trip") {
                appState.reset()
            }
        }
        .cardStyle()
    }
}

struct TripChip: View {
    var title: String

    var body: some View {
        Text(title)
            .font(AppFont.title(15))
            .foregroundStyle(AppTheme.ink)
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background(Color.white.opacity(0.6))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.6), lineWidth: 1)
            )
    }
}

struct HighlightsRow: View {
    var highlights: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Highlights")
                .font(AppFont.body(13))
                .foregroundStyle(AppTheme.slate)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(highlights, id: \.self) { highlight in
                        Text(highlight)
                            .font(AppFont.body(12))
                            .foregroundStyle(AppTheme.ink)
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .background(Color.white.opacity(0.7))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .stroke(Color.white.opacity(0.7), lineWidth: 1)
                            )
                    }
                }
            }
        }
    }
}

struct IntroHomeView: View {
    var onStart: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Plan your first trip")
                    .font(AppFont.display(30))
                    .foregroundStyle(AppTheme.ink)
                Text("Tap the pin to set up your flight and we’ll build your plan instantly.")
                    .font(AppFont.body(15))
                    .foregroundStyle(AppTheme.slate)
            }
            .padding(.top, 24)

            Spacer()

            GlobeActionView(onStart: onStart)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 24)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct GlobeActionView: View {
    var onStart: () -> Void

    var body: some View {
        ZStack {
            GlobeView()
                .frame(width: 320, height: 320)
                .shadow(color: Color.black.opacity(0.08), radius: 18, x: 0, y: 12)

            Button(action: onStart) {
                VStack(spacing: 6) {
                    Image(systemName: "mappin.circle.fill")
                        .font(.system(size: 38))
                        .foregroundStyle(AppTheme.accent)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.9))
                                .frame(width: 44, height: 44)
                        )
                    Text("Set up flight")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppTheme.ink)
                }
                .padding(6)
                .background(Color.white.opacity(0.85))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.white.opacity(0.7), lineWidth: 1)
                )
            }
            .offset(x: 70, y: -40)
        }
    }
}

struct GlobeView: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [AppTheme.sky, AppTheme.sea, AppTheme.accent.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .stroke(Color.white.opacity(0.6), lineWidth: 2)

            ForEach([0.25, 0.45, 0.65, 0.85], id: \.self) { scale in
                Ellipse()
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
                    .scaleEffect(x: 0.95, y: scale)
            }

            ForEach([-30, 0, 30], id: \.self) { degrees in
                Ellipse()
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                    .scaleEffect(x: 0.35, y: 0.95)
                    .rotationEffect(.degrees(Double(degrees)))
            }

            Circle()
                .fill(Color.white.opacity(0.15))
                .frame(width: 120, height: 120)
                .offset(x: -50, y: -40)
        }
        .overlay(
            Circle()
                .fill(Color.white.opacity(0.2))
                .blur(radius: 12)
        )
    }
}

struct SetupFlightSheet: View {
    @EnvironmentObject private var appState: AppState
    var onGenerate: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Set up your flight")
                        .font(AppFont.display(26))
                        .foregroundStyle(AppTheme.ink)
                    Text("A few details and we’ll build your plan right away.")
                        .font(AppFont.body(15))
                        .foregroundStyle(AppTheme.slate)
                }

                TripInputForm(tripInput: $appState.tripInput)

                PrimaryButton(title: "Generate Plan") {
                    onGenerate()
                }
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .navigationTitle("Flight Setup")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct TripEditSheet: View {
    @EnvironmentObject private var appState: AppState
    var onSave: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                TripInputForm(tripInput: $appState.tripInput)
                PrimaryButton(title: "Update Plan", action: onSave)
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .navigationTitle("Edit Trip")
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension View {
    func staggeredAppear(index: Int, appear: Bool) -> some View {
        self
            .opacity(appear ? 1 : 0)
            .offset(y: appear ? 0 : 16)
            .animation(.easeOut(duration: 0.6).delay(Double(index) * 0.08), value: appear)
    }
}
