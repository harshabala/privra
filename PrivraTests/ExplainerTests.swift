import Testing
@testable import Privra

@MainActor
struct ExplainerTests {
    let explainer = TemplateExplainer.shared

    @Test func testCameraExplanation() async {
        let result = await explainer.explain(permission: "kTCCServiceCamera")
        #expect(result.friendlyName == "Camera")
        #expect(result.riskLevel == .high)
        #expect(!result.explanation.isEmpty)
        #expect(!result.riskReason.isEmpty)
        #expect(result.sfSymbol == "camera.fill")
    }

    @Test func testMicrophoneExplanation() async {
        let result = await explainer.explain(permission: "kTCCServiceMicrophone")
        #expect(result.riskLevel == .high)
        #expect(result.friendlyName == "Microphone")
    }

    @Test func testAllHighRiskPermissions() async {
        let highRisk = [
            "kTCCServiceCamera", "kTCCServiceMicrophone", "kTCCServiceScreenCapture",
            "kTCCServiceAccessibility", "kTCCServiceSystemPolicyAllFiles", "kTCCServiceLocation"
        ]
        for service in highRisk {
            let result = await explainer.explain(permission: service)
            #expect(result.riskLevel == .high, "Expected high risk for \(service)")
        }
    }

    @Test func testUnknownPermissionFallback() async {
        let result = await explainer.explain(permission: "kTCCServiceSomeUnknownThing")
        #expect(result.friendlyName == "SomeUnknownThing")
        #expect(result.riskLevel == .medium)
    }

    @Test func testRiskScoreCalculation() async {
        // High risk: camera + mic + screen capture
        let highScore = await explainer.riskScore(
            permissionServices: ["kTCCServiceCamera", "kTCCServiceMicrophone", "kTCCServiceScreenCapture"],
            allowedPermissions: ["kTCCServiceCamera", "kTCCServiceMicrophone", "kTCCServiceScreenCapture"]
        )
        #expect(highScore >= 60)

        // Low risk: reminders only
        let lowScore = await explainer.riskScore(
            permissionServices: ["kTCCServiceReminders"],
            allowedPermissions: ["kTCCServiceReminders"]
        )
        #expect(lowScore < 20)
    }

    @Test func testAppSummaryHighRisk() async {
        let summary = await explainer.summarizeApp(
            name: "Zoom",
            bundleId: "us.zoom.xos",
            permissionServices: ["kTCCServiceCamera", "kTCCServiceMicrophone", "kTCCServiceAccessibility"],
            allowedPermissions: ["kTCCServiceCamera", "kTCCServiceMicrophone", "kTCCServiceAccessibility"]
        )
        #expect(summary.overallRisk == .high)
        #expect(summary.riskScore >= 60)
        #expect(!summary.oneLiner.isEmpty)
        #expect(!summary.topRisks.isEmpty)
    }

    @Test func testSystemSettingsURLs() async {
        let services = [
            "kTCCServiceCamera", "kTCCServiceMicrophone", "kTCCServiceScreenCapture",
            "kTCCServiceAccessibility", "kTCCServiceSystemPolicyAllFiles", "kTCCServiceLocation",
            "kTCCServiceAddressBook", "kTCCServiceCalendar", "kTCCServiceReminders",
            "kTCCServicePhotos", "kTCCServiceBluetoothAlways"
        ]
        for service in services {
            let result = await explainer.explain(permission: service)
            #expect(result.systemSettingsURL.hasPrefix("x-apple.systempreferences:"), "Missing settings URL for \(service)")
        }
    }
}
