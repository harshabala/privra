import Foundation

@MainActor
final class TemplateExplainer: ExplainerProtocol {
    static let shared = TemplateExplainer()
    init() {}

    // MARK: - Permission Database

    private let permissionDatabase: [String: PermissionExplanation] = [
        "kTCCServiceCamera": PermissionExplanation(
            tccService: "kTCCServiceCamera",
            friendlyName: "Camera",
            sfSymbol: "camera.fill",
            explanation: "This app can activate your Mac's camera and capture live video or photos.",
            riskReason: "Unauthorized camera access could enable covert video surveillance.",
            riskLevel: .high,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera"
        ),
        "kTCCServiceMicrophone": PermissionExplanation(
            tccService: "kTCCServiceMicrophone",
            friendlyName: "Microphone",
            sfSymbol: "mic.fill",
            explanation: "This app can record audio from your Mac's microphone at any time.",
            riskReason: "A rogue app could record private conversations without your knowledge.",
            riskLevel: .high,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone"
        ),
        "kTCCServiceScreenCapture": PermissionExplanation(
            tccService: "kTCCServiceScreenCapture",
            friendlyName: "Screen Recording",
            sfSymbol: "rectangle.dashed.badge.record",
            explanation: "This app can capture everything visible on your screen, including passwords and private documents.",
            riskReason: "Screen recording access exposes all visible content — one of the most sensitive permissions on macOS.",
            riskLevel: .high,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
        ),
        "kTCCServiceAccessibility": PermissionExplanation(
            tccService: "kTCCServiceAccessibility",
            friendlyName: "Accessibility (Control)",
            sfSymbol: "figure.arms.open",
            explanation: "This app can control your Mac: move the mouse, click buttons, read text from other apps, and simulate keyboard input.",
            riskReason: "Accessibility access grants near-complete control over your Mac and all running apps — treat it like admin access.",
            riskLevel: .high,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        ),
        "kTCCServiceSystemPolicyAllFiles": PermissionExplanation(
            tccService: "kTCCServiceSystemPolicyAllFiles",
            friendlyName: "Full Disk Access",
            sfSymbol: "internaldrive.fill",
            explanation: "This app can read and write every file on your Mac, including emails, messages, passwords, and system files.",
            riskReason: "Full Disk Access is the highest file permission — it exposes your entire digital life.",
            riskLevel: .high,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles"
        ),
        "kTCCServiceLocation": PermissionExplanation(
            tccService: "kTCCServiceLocation",
            friendlyName: "Location",
            sfSymbol: "location.fill",
            explanation: "This app can access your precise or approximate geographic location.",
            riskReason: "Location data can reveal your home address, workplace, daily routine, and travel history.",
            riskLevel: .high,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices"
        ),
        "kTCCServiceAddressBook": PermissionExplanation(
            tccService: "kTCCServiceAddressBook",
            friendlyName: "Contacts",
            sfSymbol: "person.crop.circle.fill",
            explanation: "This app can read your full contact list — names, phone numbers, emails, and addresses.",
            riskReason: "Contact data is frequently harvested for marketing or sold to data brokers.",
            riskLevel: .medium,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Contacts"
        ),
        "kTCCServiceCalendar": PermissionExplanation(
            tccService: "kTCCServiceCalendar",
            friendlyName: "Calendars",
            sfSymbol: "calendar",
            explanation: "This app can read and modify all your calendar events across all accounts.",
            riskReason: "Calendar access reveals your schedule, meetings, attendees, and location patterns.",
            riskLevel: .medium,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars"
        ),
        "kTCCServiceReminders": PermissionExplanation(
            tccService: "kTCCServiceReminders",
            friendlyName: "Reminders",
            sfSymbol: "checklist",
            explanation: "This app can read and create reminders in your Reminders app.",
            riskReason: "Reminders may contain personal notes, tasks, and private commitments.",
            riskLevel: .low,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Reminders"
        ),
        "kTCCServicePhotos": PermissionExplanation(
            tccService: "kTCCServicePhotos",
            friendlyName: "Photos",
            sfSymbol: "photo.fill",
            explanation: "This app can browse, read, or modify photos and videos in your Photos library.",
            riskReason: "Photos contain sensitive personal moments, location metadata (EXIF), and biometric data.",
            riskLevel: .medium,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Photos"
        ),
        "kTCCServiceBluetoothAlways": PermissionExplanation(
            tccService: "kTCCServiceBluetoothAlways",
            friendlyName: "Bluetooth",
            sfSymbol: "dot.radiowaves.left.and.right",
            explanation: "This app can use Bluetooth to discover and communicate with nearby devices.",
            riskReason: "Bluetooth can be used for tracking your physical location via nearby beacons.",
            riskLevel: .low,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Bluetooth"
        ),
        "kTCCServiceSpeechRecognition": PermissionExplanation(
            tccService: "kTCCServiceSpeechRecognition",
            friendlyName: "Speech Recognition",
            sfSymbol: "waveform",
            explanation: "This app can send audio to Apple's speech recognition service to convert it to text.",
            riskReason: "Speech data may be processed on-server and could expose private conversations.",
            riskLevel: .medium,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_SpeechRecognition"
        ),
        "kTCCServiceSystemPolicyDesktopFolder": PermissionExplanation(
            tccService: "kTCCServiceSystemPolicyDesktopFolder",
            friendlyName: "Desktop Folder",
            sfSymbol: "rectangle.and.hand.point.up.left.fill",
            explanation: "This app can access files saved on your Desktop.",
            riskReason: "Desktop files are often sensitive documents and work files left in plain sight.",
            riskLevel: .low,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders"
        ),
        "kTCCServiceSystemPolicyDocumentsFolder": PermissionExplanation(
            tccService: "kTCCServiceSystemPolicyDocumentsFolder",
            friendlyName: "Documents Folder",
            sfSymbol: "folder.fill",
            explanation: "This app can access all files in your Documents folder.",
            riskReason: "Documents often contain confidential personal, financial, or work files.",
            riskLevel: .medium,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders"
        ),
        "kTCCServiceSystemPolicyDownloadsFolder": PermissionExplanation(
            tccService: "kTCCServiceSystemPolicyDownloadsFolder",
            friendlyName: "Downloads Folder",
            sfSymbol: "arrow.down.circle.fill",
            explanation: "This app can access files you've downloaded from the web.",
            riskReason: "Downloads may include sensitive files, installers with private keys, or personal data.",
            riskLevel: .low,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders"
        )
    ]

    // MARK: - High-risk service keys
    private let highRiskServices: Set<String> = [
        "kTCCServiceCamera", "kTCCServiceMicrophone", "kTCCServiceScreenCapture",
        "kTCCServiceAccessibility", "kTCCServiceSystemPolicyAllFiles", "kTCCServiceLocation"
    ]

    private let mediumRiskServices: Set<String> = [
        "kTCCServiceAddressBook", "kTCCServiceCalendar", "kTCCServicePhotos",
        "kTCCServiceSpeechRecognition", "kTCCServiceSystemPolicyDocumentsFolder"
    ]

    // MARK: - ExplainerProtocol

    func explain(permission tccService: String) async -> PermissionExplanation {
        if let known = permissionDatabase[tccService] { return known }
        // Fallback for unknown services
        let cleaned = tccService.replacingOccurrences(of: "kTCCService", with: "")
        return PermissionExplanation(
            tccService: tccService,
            friendlyName: cleaned,
            sfSymbol: "lock.shield.fill",
            explanation: "This app has been granted the \"\(cleaned)\" system permission.",
            riskReason: "Unknown permission types should be reviewed carefully.",
            riskLevel: .medium,
            systemSettingsURL: "x-apple.systempreferences:com.apple.preference.security"
        )
    }

    func summarizeApp(name: String, bundleId: String, permissionServices: [String], allowedPermissions: [String]) async -> AppPrivacySummary {
        let score = await riskScore(permissionServices: permissionServices, allowedPermissions: allowedPermissions)

        let topRisks = allowedPermissions
            .filter { highRiskServices.contains($0) || mediumRiskServices.contains($0) }
            .compactMap { permissionDatabase[$0]?.riskReason }
            .prefix(3)
            .map { String($0) }

        let recommendations: [String] = allowedPermissions.compactMap { service in
            guard highRiskServices.contains(service), let exp = permissionDatabase[service] else { return nil }
            return "Consider revoking \(exp.friendlyName) access from \(name) if not actively needed"
        }.prefix(3).map { String($0) }

        let level: PermissionExplanation.RiskLevel
        switch score {
        case 60...100: level = .high
        case 40...59:  level = .medium
        default:       level = .low
        }

        let oneLiner: String
        switch level {
        case .high:   oneLiner = "\(name) has broad system access — review its permissions carefully."
        case .medium: oneLiner = "\(name) has moderate access. Some permissions may be unnecessary."
        case .low:    oneLiner = "\(name) has minimal system access. Privacy risk is low."
        }

        return AppPrivacySummary(
            appName: name,
            bundleId: bundleId,
            overallRisk: level,
            riskScore: score,
            topRisks: topRisks,
            recommendedActions: recommendations,
            oneLiner: oneLiner
        )
    }

    func riskScore(permissionServices: [String], allowedPermissions: [String]) async -> Int {
        let allowedSet = Set(allowedPermissions)
        var score = 0

        let weights: [String: Int] = [
            "kTCCServiceScreenCapture": 25,
            "kTCCServiceAccessibility": 25,
            "kTCCServiceSystemPolicyAllFiles": 25,
            "kTCCServiceCamera": 20,
            "kTCCServiceMicrophone": 20,
            "kTCCServiceLocation": 15,
            "kTCCServiceAddressBook": 10,
            "kTCCServiceCalendar": 8,
            "kTCCServicePhotos": 10,
            "kTCCServiceSpeechRecognition": 8,
            "kTCCServiceSystemPolicyDocumentsFolder": 5,
            "kTCCServiceSystemPolicyDesktopFolder": 3,
            "kTCCServiceSystemPolicyDownloadsFolder": 3,
            "kTCCServiceBluetoothAlways": 3,
            "kTCCServiceReminders": 3
        ]

        for service in allowedSet {
            score += weights[service] ?? 2
        }

        return min(score, 100)
    }

    func explainPermission(service: String, appName: String) -> String {
        if let known = permissionDatabase[service] {
            let explanation = known.explanation.replacingOccurrences(of: "This app", with: appName)
            return "\(explanation) \(known.riskReason)"
        }
        let cleaned = service.replacingOccurrences(of: "kTCCService", with: "")
        return "\(appName) has been granted the \"\(cleaned)\" system permission. Unknown permission types should be reviewed carefully."
    }

    @MainActor
    func explainRisk(for app: AppRecord) -> String {
        let permissions = app.permissions
        if permissions.isEmpty {
            return "\(app.name) has no recorded privacy permissions. Risk score is \(app.riskScore)/100."
        }
        let allowed = permissions.filter { $0.isAllowed }.map { $0.friendlyName }
        if allowed.isEmpty {
            return "\(app.name) has requested permissions but none are currently allowed. Risk score is \(app.riskScore)/100."
        }
        let riskText = app.riskScore > 70 ? "High risk due to access to sensitive system services." : (app.riskScore > 30 ? "Moderate risk based on granted permissions." : "Low risk with minimal system access.")
        return "\(app.name) has access to: \(allowed.joined(separator: ", ")). \(riskText)"
    }
}
