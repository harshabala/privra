import Foundation
import SwiftData
import Combine

struct PolicyMetadata: Sendable {
    let url: String
    let summarySnippet: String
}

@MainActor
final class PolicyAgent: ObservableObject {
    static let shared = PolicyAgent()
    @Published var isFetching = false
    
    private init() {}
    
    // Top 100+ macOS apps mapping
    let curatedPolicies: [String: PolicyMetadata] = [
        // Browsers
        "com.google.Chrome": PolicyMetadata(
            url: "https://policies.google.com/privacy",
            summarySnippet: "Google collects telemetry, sync data, device identifiers, and browsing history when synced. Location tracking may occur if permitted by OS."
        ),
        "com.apple.Safari": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple minimizes data collection with Intelligent Tracking Prevention. Safari history is end-to-end encrypted when synced via iCloud."
        ),
        "org.mozilla.firefox": PolicyMetadata(
            url: "https://www.mozilla.org/en-US/privacy/firefox/",
            summarySnippet: "Mozilla collects basic telemetry and technical interaction data. Does not sell browsing profiles or commercialize user activity."
        ),
        "com.brave.Browser": PolicyMetadata(
            url: "https://brave.com/privacy/browser/",
            summarySnippet: "Brave blocks third-party trackers and ads by default. Telemetry is anonymized and aggregated without IP storage."
        ),
        "com.operasoftware.Opera": PolicyMetadata(
            url: "https://www.opera.com/privacy",
            summarySnippet: "Opera collects device identifiers and usage telemetry. Built-in VPN and features may process network traffic through third-party servers."
        ),
        "com.microsoft.edgemac": PolicyMetadata(
            url: "https://privacy.microsoft.com/en-us/privacystatement",
            summarySnippet: "Microsoft collects diagnostic telemetry, browsing history (if synced), and interaction data to enhance SmartScreen and personalization."
        ),
        
        // Communication & Collaboration
        "com.tinyspeck.slackmacgap": PolicyMetadata(
            url: "https://slack.com/trust/privacy/privacy-policy",
            summarySnippet: "Slack collects workspace metadata, messages, file uploads, and device telemetry. Customer data is processed according to enterprise agreements."
        ),
        "us.zoom.xos": PolicyMetadata(
            url: "https://explore.zoom.us/en/privacy/",
            summarySnippet: "Zoom collects participant telemetry, device details, and meeting metadata. Audio/video content is encrypted during transmission."
        ),
        "com.microsoft.teams": PolicyMetadata(
            url: "https://privacy.microsoft.com/en-us/privacystatement",
            summarySnippet: "Microsoft Teams processes chat logs, voice telemetry, contact lists, and organizational hierarchy data under tenant privacy rules."
        ),
        "com.microsoft.teams2": PolicyMetadata(
            url: "https://privacy.microsoft.com/en-us/privacystatement",
            summarySnippet: "Microsoft Teams (New) collects diagnostic telemetry, call quality metrics, and media stream metadata for enterprise compliance."
        ),
        "ru.keepcoder.Telegram": PolicyMetadata(
            url: "https://telegram.org/privacy",
            summarySnippet: "Telegram stores cloud chats on distributed servers. Collects IP addresses, contacts, and device info. Secret chats use end-to-end encryption."
        ),
        "com.hnc.Discord": PolicyMetadata(
            url: "https://discord.com/privacy",
            summarySnippet: "Discord logs voice connection telemetry, message history, device identifiers, and running game metadata."
        ),
        "com.skype.skype": PolicyMetadata(
            url: "https://privacy.microsoft.com/en-us/privacystatement",
            summarySnippet: "Skype collects communication logs, contact books, device IDs, and location data to route calls and deliver personalized ads."
        ),
        "com.cisco.webexmeetingsapp": PolicyMetadata(
            url: "https://www.cisco.com/c/en/us/about/legal/privacy-full.html",
            summarySnippet: "Webex collects host and attendee telemetry, IP addresses, hardware specifications, and scheduling metadata."
        ),
        
        // Media & Entertainment
        "com.spotify.client": PolicyMetadata(
            url: "https://www.spotify.com/us/legal/privacy-policy/",
            summarySnippet: "Spotify logs streaming history, search queries, IP location, and device sensor data for targeted advertising and playlist recommendation."
        ),
        "org.videolan.vlc": PolicyMetadata(
            url: "https://www.videolan.org/legal.html",
            summarySnippet: "VLC is an open-source media player with zero background telemetry, user tracking, or data monetization."
        ),
        "com.handbrake.HandBrake": PolicyMetadata(
            url: "https://handbrake.fr/privacy.php",
            summarySnippet: "HandBrake collects no telemetry or personal information. All media transcoding occurs strictly locally on device."
        ),
        "com.valvesoftware.steam": PolicyMetadata(
            url: "https://store.steampowered.com/privacy_agreement/",
            summarySnippet: "Steam collects hardware benchmarks, playtime metrics, IP location, and purchase history to manage DRM and matchmaking."
        ),
        "com.epicgames.EpicGamesLauncher": PolicyMetadata(
            url: "https://www.epicgames.com/site/en-US/privacypolicy",
            summarySnippet: "Epic Games collects device identifiers, social connections, telemetry, and anti-cheat system monitoring logs."
        ),
        
        // Developer Tools
        "com.microsoft.VSCode": PolicyMetadata(
            url: "https://privacy.microsoft.com/en-us/privacystatement",
            summarySnippet: "VS Code collects crash reports and usage telemetry by default. Can be completely disabled via telemetry.telemetryLevel setting."
        ),
        "com.apple.dt.Xcode": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Xcode processes developer analytics and crash logs locally or via Apple Developer account sync with user opt-in."
        ),
        "com.docker.docker": PolicyMetadata(
            url: "https://www.docker.com/legal/docker-privacy-policy/",
            summarySnippet: "Docker Desktop logs system performance, container statistics, and IP addresses for diagnostic licensing checks."
        ),
        "com.postmanlabs.mac": PolicyMetadata(
            url: "https://www.postman.com/legal/privacy-policy/",
            summarySnippet: "Postman syncs API requests, headers, and workspace environment variables to cloud servers unless used in strict scratchpad mode."
        ),
        "com.jetbrains.intellij": PolicyMetadata(
            url: "https://www.jetbrains.com/legal/docs/privacy/privacy/",
            summarySnippet: "IntelliJ IDEA collects anonymous feature usage metrics if opted in. Source code analysis remains local to the machine."
        ),
        "com.jetbrains.pycharm": PolicyMetadata(
            url: "https://www.jetbrains.com/legal/docs/privacy/privacy/",
            summarySnippet: "PyCharm collects hardware specification logs and plugin interactions upon explicit user consent."
        ),
        "com.jetbrains.WebStorm": PolicyMetadata(
            url: "https://www.jetbrains.com/legal/docs/privacy/privacy/",
            summarySnippet: "WebStorm adheres to JetBrains privacy guidelines, processing licensing telemetry without transmitting project code."
        ),
        "com.jetbrains.goland": PolicyMetadata(
            url: "https://www.jetbrains.com/legal/docs/privacy/privacy/",
            summarySnippet: "GoLand collects environment diagnostics and IDE interaction counts when anonymous telemetry is enabled."
        ),
        "com.github.GitHubClient": PolicyMetadata(
            url: "https://docs.github.com/en/site-policy/privacy-policies/github-privacy-statement",
            summarySnippet: "GitHub Desktop logs git operations, repository metadata, and account authentication telemetry."
        ),
        "com.gitkraken.gitkraken": PolicyMetadata(
            url: "https://www.gitkraken.com/privacy",
            summarySnippet: "GitKraken collects profile metadata, repository metrics, and feature interactions for license verification."
        ),
        "com.sublimetext.4": PolicyMetadata(
            url: "https://www.sublimetext.com/privacy",
            summarySnippet: "Sublime Text checks update servers for new versions and validates license keys without logging file content."
        ),
        "com.macromates.TextMate": PolicyMetadata(
            url: "https://macromates.com/",
            summarySnippet: "TextMate operates locally without phoning home or transmitting user document data."
        ),
        "com.panic.Nova": PolicyMetadata(
            url: "https://panic.com/privacy/",
            summarySnippet: "Nova transmits extension sync data and license checks to Panic servers with high privacy standards."
        ),
        
        // Productivity & Notes
        "com.notion.id": PolicyMetadata(
            url: "https://www.notion.so/Notion-Privacy-Policy-3468d120cf614d4c9014c09f6adc9091",
            summarySnippet: "Notion stores workspace pages, uploaded media, and user interaction analytics in cloud databases."
        ),
        "com.figma.Desktop": PolicyMetadata(
            url: "https://www.figma.com/privacy/",
            summarySnippet: "Figma collects design canvas interactions, collaboration logs, IP addresses, and device telemetry."
        ),
        "com.todoist.mac.Todoist": PolicyMetadata(
            url: "https://doist.com/privacy",
            summarySnippet: "Todoist processes task names, due dates, productivity scores, and device info on cloud servers."
        ),
        "com.evernote.Evernote": PolicyMetadata(
            url: "https://evernote.com/privacy",
            summarySnippet: "Evernote syncs notes, attachments, and location tags to cloud servers. Machine learning may process snippets for search indexing."
        ),
        "com.obsidian.md": PolicyMetadata(
            url: "https://obsidian.md/privacy",
            summarySnippet: "Obsidian stores notes strictly in local markdown files. Telemetry is non-existent unless using official Sync/Publish add-ons."
        ),
        "com.microsoft.Word": PolicyMetadata(
            url: "https://privacy.microsoft.com/en-us/privacystatement",
            summarySnippet: "Microsoft Word collects document metadata, telemetry, and proofreading data when connected to cloud services."
        ),
        "com.microsoft.Excel": PolicyMetadata(
            url: "https://privacy.microsoft.com/en-us/privacystatement",
            summarySnippet: "Microsoft Excel logs formula usage metrics, cloud sync telemetry, and diagnostic reports."
        ),
        "com.microsoft.Powerpoint": PolicyMetadata(
            url: "https://privacy.microsoft.com/en-us/privacystatement",
            summarySnippet: "Microsoft PowerPoint gathers presentation telemetry, media insert analytics, and cloud collaboration records."
        ),
        
        // Cloud Storage
        "com.dropbox.client": PolicyMetadata(
            url: "https://www.dropbox.com/privacy",
            summarySnippet: "Dropbox indexes synced file names, file sizes, device identifiers, and IP addresses to synchronize storage across devices."
        ),
        "com.google.GoogleDrive": PolicyMetadata(
            url: "https://policies.google.com/privacy",
            summarySnippet: "Google Drive scans file hashes, collects metadata, and logs access patterns for synchronization and security scanning."
        ),
        "com.microsoft.OneDrive": PolicyMetadata(
            url: "https://privacy.microsoft.com/en-us/privacystatement",
            summarySnippet: "OneDrive syncs directory structures, file modification timestamps, and background telemetry."
        ),
        "com.box.desktop": PolicyMetadata(
            url: "https://www.box.com/legal/privacypolicy",
            summarySnippet: "Box monitors enterprise file workflows, access IPs, and device security posture."
        ),
        
        // Password Managers
        "com.agilebits.onepassword7": PolicyMetadata(
            url: "https://1password.com/legal/privacy/",
            summarySnippet: "1Password encrypts vault contents locally using zero-knowledge architecture. Only billing and device telemetry are transmitted."
        ),
        "com.1password.1password": PolicyMetadata(
            url: "https://1password.com/legal/privacy/",
            summarySnippet: "1Password 8 maintains zero-knowledge vault encryption while logging anonymous app stability metrics."
        ),
        "com.bitwarden.desktop": PolicyMetadata(
            url: "https://bitwarden.com/privacy/",
            summarySnippet: "Bitwarden uses end-to-end encryption for all stored secrets. Collects basic IP and device type for authentication logs."
        ),
        "com.lastpass.LastPass": PolicyMetadata(
            url: "https://www.lastpass.com/legal-center/privacy-policy",
            summarySnippet: "LastPass logs device IP, browser type, and authentication frequency. Vault data is encrypted on device."
        ),
        "com.dashlane.Dashlane": PolicyMetadata(
            url: "https://www.dashlane.com/privacy",
            summarySnippet: "Dashlane transmits encrypted password blobs and collects anonymized product usage statistics."
        ),
        
        // Creative & Design
        "com.adobe.Photoshop": PolicyMetadata(
            url: "https://www.adobe.com/privacy/policy.html",
            summarySnippet: "Adobe Photoshop collects system specifications, tool usage telemetry, and cloud document metadata."
        ),
        "com.adobe.Illustrator": PolicyMetadata(
            url: "https://www.adobe.com/privacy/policy.html",
            summarySnippet: "Adobe Illustrator tracks vector editing operations, crash logs, and Creative Cloud synchronization metrics."
        ),
        "com.adobe.PremierePro": PolicyMetadata(
            url: "https://www.adobe.com/privacy/policy.html",
            summarySnippet: "Adobe Premiere Pro logs rendering performance, hardware acceleration metrics, and project file properties."
        ),
        "com.adobe.Reader": PolicyMetadata(
            url: "https://www.adobe.com/privacy/policy.html",
            summarySnippet: "Adobe Reader monitors document open frequencies, feature interactions, and PDF cloud conversion requests."
        ),
        
        // System & Apple Apps
        "com.apple.iCal": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Calendar syncs event details via encrypted iCloud servers or configured third-party CalDAV accounts."
        ),
        "com.apple.mail": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Mail processes email headers locally. Mail Privacy Protection hides IP addresses from remote tracking pixels."
        ),
        "com.apple.Notes": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Notes supports end-to-end encryption for secure notes. Standard notes are encrypted in transit and at rest."
        ),
        "com.apple.Photos": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Photos performs facial recognition and object categorization entirely on-device using neural engines."
        ),
        "com.apple.reminders": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Reminders stores task lists securely with optional iCloud sync."
        ),
        "com.apple.finder": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Finder operates locally to manage file systems without transmitting directory indexing to Apple."
        ),
        "com.apple.SystemProfiler": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "System Information collects hardware specifications locally for hardware diagnostics."
        ),
        "com.apple.Terminal": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Terminal executes local shell commands without external telemetry."
        ),
        "com.apple.Preview": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Preview renders images and PDF documents locally without network data transmission."
        ),
        "com.apple.TextEdit": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "TextEdit processes plain text and rich text locally on disk."
        ),
        "com.apple.calculator": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Calculator runs local math computations without data collection."
        ),
        "com.apple.VoiceMemos": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Voice Memos records audio locally and syncs encrypted files via iCloud."
        ),
        "com.apple.FaceTime": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "FaceTime audio and video calls are protected by end-to-end encryption."
        ),
        "com.apple.iChat": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "iMessage uses end-to-end encryption. Apple cannot decrypt the content of your conversations."
        ),
        "com.apple.maps": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Maps uses random identifiers that reset regularly and does not associate searches with your Apple ID."
        ),
        "com.apple.weather": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Weather resolves location requests without tying coordinates to user identity."
        ),
        "com.apple.stocks": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Stocks aggregates financial news readings using anonymous identifiers."
        ),
        "com.apple.clock": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Clock manages alarms and timers locally on device."
        ),
        "com.apple.home": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "HomeKit accessory data is encrypted between your devices and home hub."
        ),
        "com.apple.news": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple News tracks article reads using random identifiers independent of other Apple services."
        ),
        "com.apple.freeform": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Freeform canvases sync across iCloud with standard encryption."
        ),
        "com.apple.shortcuts": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Shortcuts executes automation workflows locally on device."
        ),
        "com.apple.FinalCut": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Final Cut Pro performs video editing and rendering locally on device."
        ),
        "com.apple.Logic10": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Logic Pro processes audio workspaces and digital instruments locally."
        ),
        "com.apple.Keynote": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Keynote presentation creation occurs locally or via encrypted iCloud sharing."
        ),
        "com.apple.Pages": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Pages word processing operates locally with optional iCloud collaboration."
        ),
        "com.apple.Numbers": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Numbers spreadsheet calculations run locally on device."
        ),
        "com.apple.Music": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Music collects listening history to pay royalties and personalize recommendations."
        ),
        "com.apple.TV": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple TV logs playback progress and search metrics to provide Up Next synchronization."
        ),
        "com.apple.podcasts": PolicyMetadata(
            url: "https://www.apple.com/legal/privacy/en-ww/",
            summarySnippet: "Apple Podcasts collects subscription updates and listening analytics."
        ),
        
        // Utilities & Launchers
        "com.runningwithcrayons.Alfred": PolicyMetadata(
            url: "https://www.alfredapp.com/privacy/",
            summarySnippet: "Alfred keeps search histories and workflow data strictly local. Zero usage tracking."
        ),
        "com.raycast.macos": PolicyMetadata(
            url: "https://www.raycast.com/privacy",
            summarySnippet: "Raycast logs anonymous crash telemetry. Extension data stays local unless AI features are invoked."
        ),
        "org.nsc.Magnet": PolicyMetadata(
            url: "https://magnet.crowdcafe.com/privacy.html",
            summarySnippet: "Magnet window manager collects no data and communicates with no servers."
        ),
        "com.knollsoft.Rectangle": PolicyMetadata(
            url: "https://rectangleapp.com/privacy",
            summarySnippet: "Rectangle is open source and collects zero personal data or usage analytics."
        ),
        "com.flexibits.fantastical2.mac": PolicyMetadata(
            url: "https://flexibits.com/privacy",
            summarySnippet: "Fantastical processes calendar tokens securely to enable scheduling features."
        ),
        "com.readdle.smartemail-Mac": PolicyMetadata(
            url: "https://readdle.com/privacy",
            summarySnippet: "Spark Mail processes email tokens on secure cloud servers to enable push notifications and team collaboration."
        ),
        "com.superhuman.electron": PolicyMetadata(
            url: "https://superhuman.com/privacy",
            summarySnippet: "Superhuman collects email interaction metadata and keystroke timing telemetry for speed optimization."
        ),
        "com.grammarly.ProjectLlama": PolicyMetadata(
            url: "https://www.grammarly.com/privacy",
            summarySnippet: "Grammarly transmits typed text to cloud servers for AI grammatical checking. Encryption is enforced in transit."
        ),
        "com.googlecode.iterm2": PolicyMetadata(
            url: "https://iterm2.com/privacy.html",
            summarySnippet: "iTerm2 checks for updates periodically without monitoring shell activity."
        ),
        "com.transmissionbt.transmission": PolicyMetadata(
            url: "https://transmissionbt.com/privacy/",
            summarySnippet: "Transmission torrent client collects no personal telemetry."
        ),
        "org.qbittorrent.qBittorrent": PolicyMetadata(
            url: "https://www.qbittorrent.org/privacy",
            summarySnippet: "qBittorrent connects directly to peer swarms without developer data collection."
        ),
        "com.elgato.StreamDeck": PolicyMetadata(
            url: "https://www.elgato.com/en/privacy-policy",
            summarySnippet: "Stream Deck software collects device setup telemetry and plugin usage statistics."
        ),
        "com.logitech.optionsplus": PolicyMetadata(
            url: "https://www.logitech.com/en-us/legal/web-privacy-policy.html",
            summarySnippet: "Logi Options+ sends peripheral configuration telemetry and app profile switching data."
        ),
        "com.razersynapse.razer": PolicyMetadata(
            url: "https://www.razer.com/legal/privacy-policy",
            summarySnippet: "Razer Synapse tracks gaming device configurations, DPI adjustments, and cloud profile sync."
        ),
        "com.teamviewer.TeamViewer": PolicyMetadata(
            url: "https://www.teamviewer.com/en/privacy-policy/",
            summarySnippet: "TeamViewer logs connection durations, IP addresses, and device IDs for commercial usage detection."
        ),
        "com.anydesk.anydesk": PolicyMetadata(
            url: "https://anydesk.com/en/privacy",
            summarySnippet: "AnyDesk records connection timestamps and routing telemetry for network optimization."
        ),
        "com.parallels.desktop.console": PolicyMetadata(
            url: "https://www.parallels.com/about/legal/privacy/",
            summarySnippet: "Parallels Desktop monitors VM resource allocations, hardware specs, and licensing pings."
        ),
        "com.vmware.fusion": PolicyMetadata(
            url: "https://www.vmware.com/help/privacy.html",
            summarySnippet: "VMware Fusion collects customer experience improvement telemetry unless disabled."
        ),
        "com.virtualbox.app.VirtualBox": PolicyMetadata(
            url: "https://www.oracle.com/legal/privacy/",
            summarySnippet: "VirtualBox open source package collects no background telemetry."
        )
    ]
    
    @discardableResult
    func fetchPolicy(for app: AppRecord) async -> PolicyRecord {
        isFetching = true
        defer { isFetching = false }
        
        let metadata = curatedPolicies[app.bundleId] ?? PolicyMetadata(
            url: app.isSystemApp ? "https://www.apple.com/legal/privacy/en-ww/" : "https://privacy.apple.com",
            summarySnippet: app.isSystemApp ?
                "System app governed by Apple's strict macOS privacy and data minimization standards." :
                "Standard macOS sandbox privacy protections apply. No specific policy curated for \(app.name)."
        )
        
        let context = PrivacyKnowledgeGraph.shared.context
        let bundleId = app.bundleId
        let descriptor = FetchDescriptor<PolicyRecord>(
            predicate: #Predicate { $0.appBundleId == bundleId }
        )
        let existingRecord = (try? context.fetch(descriptor))?.first
        
        let record: PolicyRecord
        if let existing = existingRecord {
            record = existing
            record.previousSummary = record.summaryText
        } else {
            record = PolicyRecord(appBundleId: bundleId, appName: app.name, policyURL: metadata.url)
            context.insert(record)
        }
        
        record.policyURL = metadata.url
        record.appName = app.name
        
        // Try fetching online
        var fetchedText: String? = nil
        if let url = URL(string: metadata.url) {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 3.0
            config.timeoutIntervalForResource = 3.0
            let session = URLSession(configuration: config)
            
            if let (data, response) = try? await session.data(from: url),
               let httpResponse = response as? HTTPURLResponse,
               (200...299).contains(httpResponse.statusCode),
               let htmlString = String(data: data, encoding: .utf8) {
                let cleaned = cleanHTML(htmlString)
                fetchedText = String(cleaned.prefix(12000))
            }
        }
        
        record.rawText = fetchedText ?? metadata.summarySnippet
        
        // Analyze discrepancies
        let lowerText = (record.rawText ?? "").lowercased()
        var discrepancies: [String] = []
        
        for perm in app.permissions where perm.isAllowed {
            switch perm.tccService {
            case "kTCCServiceLocation":
                if lowerText.contains("no location") || lowerText.contains("do not track location") || (!lowerText.contains("location") && !lowerText.contains("gps") && !lowerText.contains("geographic")) {
                    discrepancies.append("• Policy claims no location tracking (or omits it), but TCC Location permission is active.")
                }
            case "kTCCServiceCamera":
                if !lowerText.contains("camera") && !lowerText.contains("video") && !lowerText.contains("photo") {
                    discrepancies.append("• Camera access granted via TCC, but privacy policy does not clearly disclose video/photo collection.")
                }
            case "kTCCServiceMicrophone":
                if !lowerText.contains("microphone") && !lowerText.contains("audio") && !lowerText.contains("voice") && !lowerText.contains("sound") {
                    discrepancies.append("• Microphone access granted via TCC, but privacy policy lacks clear audio recording disclosures.")
                }
            case "kTCCServiceScreenCapture":
                discrepancies.append("• High-Risk Access: Screen Recording permission granted. App can observe all visible screen contents.")
            case "kTCCServiceAccessibility":
                discrepancies.append("• High-Risk Access: Accessibility control granted. App can control cursor, keystrokes, and other apps.")
            case "kTCCServiceSystemPolicyAllFiles":
                discrepancies.append("• High-Risk Access: Full Disk Access granted. App can read/write all personal files and system databases.")
            case "kTCCServiceAddressBook":
                if !lowerText.contains("contact") && !lowerText.contains("address book") {
                    discrepancies.append("• Contacts access granted via TCC, but policy lacks explicit contact data harvesting disclosures.")
                }
            default:
                break
            }
        }
        
        let summaryHeader = "Official Policy Summary:\n\(metadata.summarySnippet)\n\n"
        if discrepancies.isEmpty {
            if app.permissions.contains(where: { $0.isAllowed }) {
                record.summaryText = summaryHeader + "✅ Verified Alignment: Active TCC permissions correspond with stated policy data disclosures."
            } else {
                record.summaryText = summaryHeader + "✅ Minimal Footprint: No active TCC permissions granted. App runs within sandboxed boundaries."
            }
        } else {
            record.summaryText = summaryHeader + "⚠️ Discrepancies & Privilege Warnings:\n" + discrepancies.joined(separator: "\n")
        }
        
        if let prev = record.previousSummary, prev != record.summaryText {
            record.hasChanges = true
        } else {
            record.hasChanges = false
        }
        
        record.fetchedAt = Date()
        try? context.save()
        return record
    }
    
    private func cleanHTML(_ html: String) -> String {
        var s = html.replacingOccurrences(of: "<script[^>]*>[\\s\\S]*?</script>", with: " ", options: .caseInsensitive.union(.regularExpression), range: nil)
        s = s.replacingOccurrences(of: "<style[^>]*>[\\s\\S]*?</style>", with: " ", options: .caseInsensitive.union(.regularExpression), range: nil)
        s = s.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression, range: nil)
        s = s.replacingOccurrences(of: "&nbsp;", with: " ")
             .replacingOccurrences(of: "&amp;", with: "&")
             .replacingOccurrences(of: "&lt;", with: "<")
             .replacingOccurrences(of: "&gt;", with: ">")
        let words = s.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        return words.joined(separator: " ")
    }
}
