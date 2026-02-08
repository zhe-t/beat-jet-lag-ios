import SwiftUI

import UIKit

enum AppTheme {
    static let sunrise = Color(red: 0.98, green: 0.80, blue: 0.63)
    static let sky = Color(red: 0.74, green: 0.87, blue: 0.97)
    static let sea = Color(red: 0.61, green: 0.86, blue: 0.83)
    static let ink = Color(red: 0.10, green: 0.16, blue: 0.22)
    static let slate = Color(red: 0.38, green: 0.46, blue: 0.55)
    static let accent = Color(red: 0.16, green: 0.55, blue: 0.80)
    static let card = Color.white.opacity(0.96)
    static let border = Color.white.opacity(0.7)
    static let field = Color(red: 0.94, green: 0.97, blue: 1.0)
    static let fieldBorder = Color.white.opacity(0.8)

    // Globe overlay colors
    static let flightArc = Color(red: 0.16, green: 0.55, blue: 0.80)
    static let flightArcSelected = Color(red: 0.20, green: 0.65, blue: 0.95)
    static let flightArcPast = Color(red: 0.38, green: 0.46, blue: 0.55)
    static let airportMarker = Color(red: 0.16, green: 0.55, blue: 0.80)
    static let overlayBackground = Color.white.opacity(0.85)

    // UIColor versions for MapKit
    static let flightArcUIColor = UIColor(red: 0.16, green: 0.55, blue: 0.80, alpha: 1.0)
    static let flightArcSelectedUIColor = UIColor(red: 0.20, green: 0.65, blue: 0.95, alpha: 1.0)
    static let flightArcPastUIColor = UIColor(red: 0.38, green: 0.46, blue: 0.55, alpha: 0.5)
    static let airportMarkerUIColor = UIColor(red: 0.16, green: 0.55, blue: 0.80, alpha: 1.0)
}

enum AppFont {
    static func display(_ size: CGFloat) -> Font {
        Font.custom("AvenirNext-DemiBold", size: size)
    }

    static func title(_ size: CGFloat) -> Font {
        Font.custom("AvenirNext-Medium", size: size)
    }

    static func body(_ size: CGFloat) -> Font {
        Font.custom("AvenirNext-Regular", size: size)
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [AppTheme.sky, AppTheme.sea, .white],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(AppTheme.sunrise.opacity(0.35))
                .frame(width: 260, height: 260)
                .offset(x: -120, y: -240)
                .blur(radius: 8)

            Circle()
                .fill(AppTheme.accent.opacity(0.12))
                .frame(width: 320, height: 320)
                .offset(x: 140, y: -180)
                .blur(radius: 12)

            RoundedRectangle(cornerRadius: 120, style: .continuous)
                .fill(Color.white.opacity(0.25))
                .frame(width: 320, height: 140)
                .rotationEffect(.degrees(-12))
                .offset(x: 80, y: 260)
                .blur(radius: 2)
        }
    }
}

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(18)
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.07), radius: 14, x: 0, y: 8)
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardModifier())
    }
}

struct PrimaryButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: {
            HapticManager.tap()
            action()
        }) {
            Text(title)
                .font(AppFont.title(16))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [AppTheme.accent, AppTheme.accent.opacity(0.85)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: AppTheme.accent.opacity(0.28), radius: 10, x: 0, y: 8)
        }
    }
}

struct SecondaryButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: {
            HapticManager.lightTap()
            action()
        }) {
            Text(title)
                .font(AppFont.title(15))
                .foregroundStyle(AppTheme.accent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.accent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }
}
