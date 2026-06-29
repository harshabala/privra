import Testing
import Foundation
@testable import Privra

@MainActor
struct NotificationServiceTests {
    @Test func testSingletonCreation() {
        let service = NotificationService.shared
        #expect(service != nil)
    }
    
    @Test func testSendPrivacyAlertDoesNotCrash() {
        let service = NotificationService.shared
        service.sendPrivacyAlert(title: "Test Alert", body: "Test body")
        #expect(true)
    }
}
