import UIKit

enum HapticManager {
    private static let impactLight = UIImpactFeedbackGenerator(style: .light)
    private static let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private static let impactHeavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let impactSoft = UIImpactFeedbackGenerator(style: .soft)
    private static let impactRigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let selection = UISelectionFeedbackGenerator()
    private static let notification = UINotificationFeedbackGenerator()

    static func prepare() {
        impactLight.prepare()
        impactMedium.prepare()
        selection.prepare()
        notification.prepare()
    }

    // Light tap - for subtle UI interactions
    static func lightTap() {
        impactLight.impactOccurred()
    }

    // Medium tap - for button presses
    static func tap() {
        impactMedium.impactOccurred()
    }

    // Heavy tap - for significant actions
    static func heavyTap() {
        impactHeavy.impactOccurred()
    }

    // Soft tap - for toggles and switches
    static func softTap() {
        impactSoft.impactOccurred()
    }

    // Rigid tap - for precise selections
    static func rigidTap() {
        impactRigid.impactOccurred()
    }

    // Selection changed - for scrolling through options
    static func selectionChanged() {
        selection.selectionChanged()
    }

    // Success - for completed actions
    static func success() {
        notification.notificationOccurred(.success)
    }

    // Warning - for alerts
    static func warning() {
        notification.notificationOccurred(.warning)
    }

    // Error - for failed actions
    static func error() {
        notification.notificationOccurred(.error)
    }
}
