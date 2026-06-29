import Testing
import Foundation
@testable import Privra

@MainActor
struct ScanCoordinatorTests {
    @Test func testSingletonAndInitialState() {
        let coordinator = ScanCoordinator.shared
        #expect(coordinator != nil)
    }
    
    @Test func testRunScanCompletes() async {
        let coordinator = ScanCoordinator.shared
        await coordinator.runScan()
        #expect(coordinator.isScanning == false)
        #expect(coordinator.lastScanDate != nil)
    }
}
