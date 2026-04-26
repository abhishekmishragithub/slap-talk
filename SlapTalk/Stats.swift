import Foundation
import Combine
import SwiftUI

// Persistent slap counters — survives launches via UserDefaults.
final class SlapStats: ObservableObject {

    // MARK: - Counters
    @Published var totalSlaps: Int = 0
    @Published var lightSlaps: Int = 0
    @Published var mediumSlaps: Int = 0
    @Published var hardSlaps: Int = 0
    @Published var combos: Int = 0

    /// "yyyy-MM-dd" → slap count, last 30 days kept (calendar heatmap)
    @Published var dailyHistory: [String: Int] = [:]

    /// "personality_id" → slap count
    @Published var perPersonality: [String: Int] = [:]

    // MARK: - Persistence

    private let defaults = UserDefaults.standard
    private let key = "slaptalk.stats.v1"

    init() { load() }

    func recordSlap(tier: SlapTier, personality: String) {
        totalSlaps += 1
        switch tier {
        case .light:  lightSlaps  += 1
        case .medium: mediumSlaps += 1
        case .hard:   hardSlaps   += 1
        }
        perPersonality[personality, default: 0] += 1

        let day = Self.dayKey(Date())
        dailyHistory[day, default: 0] += 1
        // Keep last 31 days max
        if dailyHistory.count > 31 {
            let cutoff = Calendar.current.date(byAdding: .day, value: -31, to: Date())!
            let cutoffKey = Self.dayKey(cutoff)
            for k in dailyHistory.keys where k < cutoffKey {
                dailyHistory.removeValue(forKey: k)
            }
        }
        save()
    }

    func recordCombo() {
        combos += 1
        save()
    }

    func reset() {
        totalSlaps = 0; lightSlaps = 0; mediumSlaps = 0; hardSlaps = 0
        combos = 0; dailyHistory = [:]; perPersonality = [:]
        save()
    }

    // MARK: - Derived UI helpers

    var topPersonality: String? {
        perPersonality.max(by: { $0.value < $1.value })?.key
    }
    var lightPct: Double {
        totalSlaps > 0 ? Double(lightSlaps) / Double(totalSlaps) : 0
    }
    var mediumPct: Double {
        totalSlaps > 0 ? Double(mediumSlaps) / Double(totalSlaps) : 0
    }
    var hardPct: Double {
        totalSlaps > 0 ? Double(hardSlaps) / Double(totalSlaps) : 0
    }
    var slapsToday: Int {
        dailyHistory[Self.dayKey(Date())] ?? 0
    }

    /// 30-day heatmap, oldest → newest
    func last30Days() -> [(day: Date, count: Int)] {
        let cal = Calendar.current
        var out: [(Date, Int)] = []
        for i in (0..<30).reversed() {
            let day = cal.date(byAdding: .day, value: -i, to: Date())!
            let key = Self.dayKey(day)
            out.append((day, dailyHistory[key] ?? 0))
        }
        return out
    }

    // MARK: - Codable persistence

    private struct Snapshot: Codable {
        var totalSlaps: Int
        var lightSlaps: Int
        var mediumSlaps: Int
        var hardSlaps: Int
        var combos: Int
        var dailyHistory: [String: Int]
        var perPersonality: [String: Int]
    }

    private func load() {
        guard let data = defaults.data(forKey: key),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        totalSlaps = s.totalSlaps
        lightSlaps = s.lightSlaps
        mediumSlaps = s.mediumSlaps
        hardSlaps = s.hardSlaps
        combos = s.combos
        dailyHistory = s.dailyHistory
        perPersonality = s.perPersonality
    }

    private func save() {
        let s = Snapshot(totalSlaps: totalSlaps, lightSlaps: lightSlaps,
                         mediumSlaps: mediumSlaps, hardSlaps: hardSlaps,
                         combos: combos, dailyHistory: dailyHistory,
                         perPersonality: perPersonality)
        if let data = try? JSONEncoder().encode(s) {
            defaults.set(data, forKey: key)
        }
    }

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    private static func dayKey(_ d: Date) -> String { dayFormatter.string(from: d) }
}
