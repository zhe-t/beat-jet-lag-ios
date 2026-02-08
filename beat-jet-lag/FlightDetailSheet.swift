import SwiftUI

struct FlightDetailSheet: View {
    let flight: Flight
    var onViewPlan: () -> Void
    var onDelete: () -> Void
    var onEdit: ((Flight) -> Void)?

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteConfirmation = false
    @State private var showPlanView = false
    @State private var showEditSheet = false

    var body: some View {
        ZStack {
            AppBackground()
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    // Route header
                    routeHeader

                    // Flight details card
                    flightDetailsCard

                    // Timezone info card
                    timezoneCard

                    // Action buttons
                    actionButtons
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle("Flight Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
        .preferredColorScheme(.light)
        .alert("Delete Flight", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                HapticManager.warning()
                onDelete()
            }
        } message: {
            Text("Are you sure you want to delete this flight? This action cannot be undone.")
        }
        .sheet(isPresented: $showPlanView) {
            NavigationStack {
                ZStack {
                    AppBackground()
                        .ignoresSafeArea()

                    ScrollView {
                        VStack(spacing: 16) {
                            if let plan = appState.plan {
                                ForEach(plan.days) { day in
                                    PlanDaySection(day: day)
                                }
                            } else {
                                VStack(spacing: 12) {
                                    ProgressView()
                                        .tint(AppTheme.accent)
                                    Text("Generating your plan...")
                                        .font(AppFont.body(15))
                                        .foregroundStyle(AppTheme.slate)
                                }
                                .padding(.top, 40)
                            }
                        }
                        .padding(16)
                    }
                }
                .navigationTitle("Jet Lag Plan")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { showPlanView = false }
                    }
                }
            }
            .preferredColorScheme(.light)
        }
        .sheet(isPresented: $showEditSheet) {
            NavigationStack {
                EditFlightSheet(flight: flight) { updatedFlight in
                    onEdit?(updatedFlight)
                    dismiss()
                }
            }
        }
    }

    private var routeHeader: some View {
        VStack(spacing: 16) {
            HStack(spacing: 20) {
                // Origin
                VStack(spacing: 4) {
                    Text(flight.origin.id)
                        .font(AppFont.display(32))
                        .foregroundStyle(AppTheme.ink)
                    Text(flight.origin.city)
                        .font(AppFont.body(14))
                        .foregroundStyle(AppTheme.slate)
                }

                // Arrow with flight icon
                VStack(spacing: 4) {
                    Image(systemName: "airplane")
                        .font(.system(size: 20))
                        .foregroundStyle(AppTheme.accent)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppTheme.slate)
                }

                // Destination
                VStack(spacing: 4) {
                    Text(flight.destination.id)
                        .font(AppFont.display(32))
                        .foregroundStyle(AppTheme.ink)
                    Text(flight.destination.city)
                        .font(AppFont.body(14))
                        .foregroundStyle(AppTheme.slate)
                }
            }

            // Status badge
            statusBadge
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [AppTheme.sky.opacity(0.3), AppTheme.sea.opacity(0.2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.6), lineWidth: 1)
        )
    }

    private var statusBadge: some View {
        Group {
            if flight.isPast {
                Label("Completed", systemImage: "checkmark.circle.fill")
                    .font(AppFont.body(13))
                    .foregroundStyle(AppTheme.slate)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.slate.opacity(0.15))
                    .clipShape(Capsule())
            } else if flight.isActive {
                Label("In Progress", systemImage: "airplane.circle.fill")
                    .font(AppFont.body(13))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.accent.opacity(0.15))
                    .clipShape(Capsule())
            } else {
                Label("Upcoming", systemImage: "clock.fill")
                    .font(AppFont.body(13))
                    .foregroundStyle(AppTheme.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(AppTheme.accent.opacity(0.15))
                    .clipShape(Capsule())
            }
        }
    }

    private var flightDetailsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Flight Details")
                .font(AppFont.title(17))
                .foregroundStyle(AppTheme.ink)

            VStack(spacing: 12) {
                detailRow(icon: "calendar", label: "Departure", value: formatDate(flight.departure))
                Divider().opacity(0.3)
                detailRow(icon: "calendar.badge.clock", label: "Arrival", value: formatDate(flight.arrival))
                Divider().opacity(0.3)
                detailRow(icon: "bag", label: "Stay Length", value: "\(flight.stayLengthDays) days")
            }
        }
        .cardStyle()
    }

    private var timezoneCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Timezone Shift")
                .font(AppFont.title(17))
                .foregroundStyle(AppTheme.ink)

            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(flight.origin.timezone.abbreviation() ?? "")
                        .font(AppFont.display(18))
                        .foregroundStyle(AppTheme.ink)
                    Text("Origin")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppTheme.slate)
                }

                Image(systemName: "arrow.right")
                    .foregroundStyle(AppTheme.slate)

                VStack(alignment: .leading, spacing: 4) {
                    Text(flight.destination.timezone.abbreviation() ?? "")
                        .font(AppFont.display(18))
                        .foregroundStyle(AppTheme.ink)
                    Text("Destination")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppTheme.slate)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(timezoneOffsetText)
                        .font(AppFont.display(18))
                        .foregroundStyle(flight.timezoneOffset >= 0 ? AppTheme.accent : AppTheme.sunrise)
                    Text("Shift")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppTheme.slate)
                }
            }

            Text(jetLagAdvice)
                .font(AppFont.body(14))
                .foregroundStyle(AppTheme.slate)
                .padding(.top, 4)
        }
        .cardStyle()
    }

    private var timezoneOffsetText: String {
        let offset = flight.timezoneOffset
        if offset >= 0 {
            return "+\(offset)h"
        } else {
            return "\(offset)h"
        }
    }

    private var jetLagAdvice: String {
        let offset = abs(flight.timezoneOffset)
        switch offset {
        case 0...3:
            return "Minimal jet lag expected. Light adjustment may be needed."
        case 4...6:
            return "Moderate jet lag. Plan 2-3 days for adjustment."
        case 7...9:
            return "Significant jet lag. Plan 4-5 days for full adjustment."
        default:
            return "Major timezone shift. Full adjustment may take a week."
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            if onEdit != nil {
                PrimaryButton(title: "Edit Flight") {
                    showEditSheet = true
                }
            }

            SecondaryButton(title: "View Jet Lag Plan") {
                Task {
                    await appState.generatePlan(for: flight)
                    showPlanView = true
                }
            }

            Button(action: {
                showDeleteConfirmation = true
            }) {
                Text("Delete Flight")
                    .font(AppFont.body(15))
                    .foregroundStyle(.red)
            }
            .padding(.top, 8)
        }
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(AppTheme.accent)
                .frame(width: 24)

            Text(label)
                .font(AppFont.body(15))
                .foregroundStyle(AppTheme.slate)

            Spacer()

            Text(value)
                .font(AppFont.title(15))
                .foregroundStyle(AppTheme.ink)
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy 'at' h:mm a"
        return formatter.string(from: date)
    }
}

#Preview {
    NavigationStack {
        FlightDetailSheet(
            flight: Flight(
                origin: AirportDatabase.shared.airport(for: "JFK")!,
                destination: AirportDatabase.shared.airport(for: "CDG")!,
                departure: Date(),
                arrival: Date().addingTimeInterval(8 * 3600),
                stayLengthDays: 5
            ),
            onViewPlan: {},
            onDelete: {},
            onEdit: { _ in }
        )
        .environmentObject(AppState())
    }
}
