import Foundation
import AppKit
import SwiftData
import Security

// MARK: - Sendable metadata struct (populated off main actor)

struct AppMetadata: Sendable {
    let bundleId: String
    let name: String
    let version: String
    let appPath: String
    let isSystemApp: Bool
    let riskScore: Int
}

// MARK: - Agent

@MainActor
final class AppInventoryAgent: ObservableObject {
    static let shared = AppInventoryAgent()
    @Published var isScanning = false

    private init() {}

    func scanInstalledApps() async -> [AppRecord] {
        isScanning = true
        defer { isScanning = false }

        // Gather metadata off the main actor (filesystem + plist work)
        let metadataList = await Task.detached(priority: .userInitiated) {
            await self.gatherAppMetadata()
        }.value

        // Back on @MainActor: write to the graph
        var discoveredApps: [AppRecord] = []
        for metadata in metadataList {
            // Load icon on main actor (NSWorkspace is MainActor-isolated)
            var iconData: Data? = nil
            let image = NSWorkspace.shared.icon(forFile: metadata.appPath)
            if let tiff = image.tiffRepresentation,
               let bitmap = NSBitmapImageRep(data: tiff) {
                iconData = bitmap.representation(using: .png, properties: [:])
            }

            if let existingApp = PrivacyKnowledgeGraph.shared.app(for: metadata.bundleId) {
                existingApp.name = metadata.name
                existingApp.version = metadata.version
                existingApp.appPath = metadata.appPath
                if let newIcon = iconData {
                    existingApp.iconData = newIcon
                }
                existingApp.riskScore = max(existingApp.riskScore, metadata.riskScore)
                existingApp.lastScanned = Date()
                discoveredApps.append(existingApp)
            } else {
                let newApp = AppRecord(
                    name: metadata.name,
                    bundleId: metadata.bundleId,
                    version: metadata.version,
                    appPath: metadata.appPath,
                    isSystemApp: metadata.isSystemApp
                )
                newApp.iconData = iconData
                newApp.riskScore = metadata.riskScore
                PrivacyKnowledgeGraph.shared.addApp(newApp)
                discoveredApps.append(newApp)
            }
        }

        try? PrivacyKnowledgeGraph.shared.context.save()
        return discoveredApps
    }

    // MARK: - Off-actor filesystem work

    nonisolated func gatherAppMetadata() async -> [AppMetadata] {
        let fileManager = FileManager.default
        let homeAppsPath = fileManager.homeDirectoryForCurrentUser
            .appendingPathComponent("Applications").path
        let searchDirectories = ["/Applications", "/System/Applications", homeAppsPath]

        var appBundlePaths: Set<String> = []
        for dir in searchDirectories {
            findAppBundles(
                in: dir,
                fileManager: fileManager,
                results: &appBundlePaths,
                currentDepth: 0,
                maxDepth: 2
            )
        }

        var results: [AppMetadata] = []
        for appPath in appBundlePaths.sorted() {
            await Task.yield()

            let plistPath = (appPath as NSString).appendingPathComponent("Contents/Info.plist")
            guard let plistData = fileManager.contents(atPath: plistPath),
                  let plistDict = (try? PropertyListSerialization.propertyList(
                      from: plistData, options: [], format: nil)) as? [String: Any] else {
                continue
            }

            guard let bundleId = plistDict["CFBundleIdentifier"] as? String,
                  !bundleId.isEmpty else {
                continue
            }

            let name = plistDict["CFBundleDisplayName"] as? String
                ?? plistDict["CFBundleName"] as? String
                ?? plistDict["CFBundleExecutable"] as? String
                ?? (appPath as NSString).lastPathComponent
                    .replacingOccurrences(of: ".app", with: "")

            let version = plistDict["CFBundleShortVersionString"] as? String
                ?? plistDict["CFBundleVersion"] as? String
                ?? "1.0"

            let isSystemApp = appPath.hasPrefix("/System") || bundleId.hasPrefix("com.apple.")

            var riskScore = 0
            if !isSystemApp {
                var staticCode: SecStaticCode?
                let url = URL(fileURLWithPath: appPath) as CFURL
                var isSigned = false
                if SecStaticCodeCreateWithPath(url, [], &staticCode) == errSecSuccess, let code = staticCode {
                    if SecStaticCodeCheckValidity(code, [], nil) == errSecSuccess {
                        isSigned = true
                    }
                }
                if !isSigned {
                    riskScore += 25
                }

                let frameworksPath = (appPath as NSString).appendingPathComponent("Contents/Frameworks")
                let telemetryNames = ["Crashlytics", "Firebase", "Sentry", "AppCenter", "Flurry", "Mixpanel", "Analytics", "NewRelic", "Datadog", "Bugsnag", "Instabug"]
                var hasTelemetry = false
                if let frameworks = try? fileManager.contentsOfDirectory(atPath: frameworksPath) {
                    for fw in frameworks {
                        for telemetry in telemetryNames {
                            if fw.localizedCaseInsensitiveContains(telemetry) {
                                hasTelemetry = true
                                break
                            }
                        }
                        if hasTelemetry { break }
                    }
                }
                if hasTelemetry {
                    riskScore += 10
                }

                if plistDict["NSCameraUsageDescription"] != nil { riskScore += 15 }
                if plistDict["NSMicrophoneUsageDescription"] != nil { riskScore += 15 }
                if plistDict["NSScreenCaptureUsageDescription"] != nil { riskScore += 15 }
                if plistDict["NSAccessibilityUsageDescription"] != nil { riskScore += 15 }

                if plistDict["NSLocationWhenInUseUsageDescription"] != nil
                    || plistDict["NSLocationAlwaysAndWhenInUseUsageDescription"] != nil {
                    riskScore += 5
                }
                if plistDict["NSAddressBookUsageDescription"] != nil { riskScore += 5 }
                if plistDict["NSCalendarsUsageDescription"] != nil { riskScore += 5 }
                if plistDict["NSRemindersUsageDescription"] != nil { riskScore += 5 }
                if plistDict["NSPhotoLibraryUsageDescription"] != nil { riskScore += 5 }
                if plistDict["NSBluetoothAlwaysUsageDescription"] != nil
                    || plistDict["NSBluetoothPeripheralUsageDescription"] != nil {
                    riskScore += 5
                }
                
                riskScore = min(riskScore, 100)
            }

            results.append(AppMetadata(
                bundleId: bundleId,
                name: name,
                version: version,
                appPath: appPath,
                isSystemApp: isSystemApp,
                riskScore: riskScore
            ))
        }
        return results
    }

    // MARK: - Private helpers

    private nonisolated func findAppBundles(
        in directory: String,
        fileManager: FileManager,
        results: inout Set<String>,
        currentDepth: Int,
        maxDepth: Int
    ) {
        guard currentDepth <= maxDepth else { return }
        guard let contents = try? fileManager.contentsOfDirectory(atPath: directory) else { return }

        for item in contents {
            if item.hasPrefix(".") { continue }
            let fullPath = (directory as NSString).appendingPathComponent(item)
            var isDir: ObjCBool = false
            guard fileManager.fileExists(atPath: fullPath, isDirectory: &isDir) else { continue }

            if item.hasSuffix(".app") {
                results.insert(fullPath)
            } else if isDir.boolValue {
                findAppBundles(
                    in: fullPath,
                    fileManager: fileManager,
                    results: &results,
                    currentDepth: currentDepth + 1,
                    maxDepth: maxDepth
                )
            }
        }
    }
}
