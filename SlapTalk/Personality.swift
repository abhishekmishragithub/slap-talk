import Foundation

// MARK: - Manifest models

struct LineEntry: Codable, Identifiable {
    let file: String
    let text: String
    var id: String { file }
}

struct PersonalityData: Codable {
    let label: String
    let subtitle: String?
    let voice_id: String
    let model: String?
    let tier1: [LineEntry]?
    let tier2: [LineEntry]?
    let tier3: [LineEntry]?
    let combo: [LineEntry]?
    let idle:  [LineEntry]?
    let quit:  [LineEntry]?
    // contextual triggers
    let time_morning:    [LineEntry]?
    let time_afternoon:  [LineEntry]?
    let time_lateNight:  [LineEntry]?
    let app_leaving:     [LineEntry]?
    let app_returning:   [LineEntry]?
    let lid_closing:     [LineEntry]?
    let lid_opening:     [LineEntry]?
    let blow:            [LineEntry]?
    let clipboard:       [LineEntry]?
    let screenshot:      [LineEntry]?
    let whistle:         [LineEntry]?
    let idle_sleep:      [LineEntry]?
    let idle_wake:       [LineEntry]?
}

struct Manifest: Codable {
    let personalities: [String: PersonalityData]
}

// MARK: - Slap intensity

enum SlapTier: Int, CaseIterable {
    case light = 1, medium = 2, hard = 3

    var label: String {
        switch self { case .light: return "tap"; case .medium: return "smack"; case .hard: return "slap" }
    }
}

// MARK: - Mood arc

enum Mood: Int, CaseIterable {
    case chill = 0, annoyed = 1, frustrated = 2, angry = 3, enraged = 4, quit = 5

    var label: String {
        switch self {
        case .chill:      return "chill"
        case .annoyed:    return "annoyed"
        case .frustrated: return "frustrated"
        case .angry:      return "angry"
        case .enraged:    return "enraged"
        case .quit:       return "🚪 walked off"
        }
    }
}

// MARK: - Manifest loader

final class ManifestStore {
    static let shared = ManifestStore()
    let manifest: Manifest
    let audioRoot: URL

    private init() {
        // Bundle Resources first, fall back to ../audio for dev runs.
        let bundle = Bundle.main
        if let m = bundle.url(forResource: "manifest", withExtension: "json"),
           let data = try? Data(contentsOf: m),
           let parsed = try? JSONDecoder().decode(Manifest.self, from: data) {
            self.manifest = parsed
            self.audioRoot = bundle.resourceURL!.appendingPathComponent("audio")
            return
        }
        // Dev: read from project root next to the binary
        let exe = bundle.executableURL ?? URL(fileURLWithPath: CommandLine.arguments[0])
        let projectRoot = exe.deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let m = projectRoot.appendingPathComponent("manifest.json")
        let data = (try? Data(contentsOf: m)) ?? Data()
        self.manifest = (try? JSONDecoder().decode(Manifest.self, from: data))
            ?? Manifest(personalities: [:])
        self.audioRoot = projectRoot.appendingPathComponent("audio")
    }

    func lines(personality: String, tier: String) -> [LineEntry] {
        guard let p = manifest.personalities[personality] else { return [] }
        switch tier {
        case "tier1": return p.tier1 ?? []
        case "tier2": return p.tier2 ?? []
        case "tier3": return p.tier3 ?? []
        case "combo": return p.combo ?? []
        case "idle":  return p.idle  ?? []
        case "quit":  return p.quit  ?? []
        case "time_morning":   return p.time_morning   ?? []
        case "time_afternoon": return p.time_afternoon ?? []
        case "time_lateNight": return p.time_lateNight ?? []
        case "app_leaving":    return p.app_leaving    ?? []
        case "app_returning":  return p.app_returning  ?? []
        case "lid_closing":    return p.lid_closing    ?? []
        case "lid_opening":    return p.lid_opening    ?? []
        case "blow":           return p.blow           ?? []
        case "clipboard":      return p.clipboard      ?? []
        case "screenshot":     return p.screenshot     ?? []
        case "whistle":        return p.whistle        ?? []
        case "idle_sleep":     return p.idle_sleep     ?? []
        case "idle_wake":      return p.idle_wake      ?? []
        default: return []
        }
    }

    func url(for line: LineEntry) -> URL {
        audioRoot.appendingPathComponent(line.file)
    }

    func sfxURL(_ name: String) -> URL? {
        let p = audioRoot.appendingPathComponent("sfx").appendingPathComponent("\(name).wav")
        return FileManager.default.fileExists(atPath: p.path) ? p : nil
    }
}
