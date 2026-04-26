import SwiftUI

// Slap-stats overlay. Big numbers, tier breakdown, per-personality bar
// chart, calendar heatmap of the last 30 days. Neubrutalist styling so it
// matches the rest of the app.
struct StatsSheet: View {
    @ObservedObject var stats: SlapStats
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                // Top-line numbers
                HStack(spacing: 10) {
                    bigStat(label: "TOTAL", value: "\(stats.totalSlaps)")
                    bigStat(label: "TODAY", value: "\(stats.slapsToday)")
                    bigStat(label: "COMBOS", value: "\(stats.combos)")
                }

                // Tier distribution
                section("INTENSITY") {
                    VStack(alignment: .leading, spacing: 6) {
                        tierRow("light",  pct: stats.lightPct,
                                count: stats.lightSlaps,
                                color: Theme.moodColor(0))
                        tierRow("medium", pct: stats.mediumPct,
                                count: stats.mediumSlaps,
                                color: Theme.moodColor(2))
                        tierRow("hard",   pct: stats.hardPct,
                                count: stats.hardSlaps,
                                color: Theme.moodColor(4))
                    }
                }

                // Per-personality leaderboard
                section("BY CHARACTER") {
                    if stats.perPersonality.isEmpty {
                        Text("nothing slapped yet")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Theme.textTert)
                    } else {
                        let sorted = stats.perPersonality.sorted { $0.value > $1.value }
                        let max = sorted.first?.value ?? 1
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(sorted, id: \.key) { entry in
                                personalityRow(id: entry.key,
                                               count: entry.value,
                                               max: max)
                            }
                        }
                    }
                }

                // 30-day heatmap
                section("LAST 30 DAYS") {
                    HeatmapGrid(days: stats.last30Days())
                }

                // Reset
                Button(action: { stats.reset() }) {
                    Text("RESET STATS")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .tracking(1.2)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Theme.panel)
                        .overlay(Rectangle().stroke(.black, lineWidth: 2))
                        .foregroundColor(.black)
                        .compositingGroup()
                        .shadow(color: .black, radius: 0, x: 3, y: 3)
                }
                .buttonStyle(.plain)
            }
            .padding(20)
        }
        .frame(width: 380, height: 580)
        .background(Theme.bg)
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text("SLAP STATS")
                .font(.system(size: 16, weight: .black, design: .rounded))
                .tracking(1.5)
                .foregroundColor(.black)
            Spacer()
            Button("done", action: { dismiss() })
                .buttonStyle(.plain)
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .padding(.horizontal, 12).padding(.vertical, 5)
                .background(Theme.accent(for: "peter"))
                .overlay(Rectangle().stroke(.black, lineWidth: 2))
                .foregroundColor(.black)
                .compositingGroup()
                .shadow(color: .black, radius: 0, x: 3, y: 3)
        }
    }

    // MARK: - Building blocks

    private func bigStat(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .tracking(1.5)
                .foregroundColor(Theme.textSec)
            Text(value)
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundColor(.black)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Theme.panel)
        .overlay(Rectangle().stroke(.black, lineWidth: 2.5))
        .compositingGroup()
        .shadow(color: .black, radius: 0, x: 4, y: 4)
    }

    private func section<Content: View>(_ title: String,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(1.6)
                .foregroundColor(Theme.textSec)
            content()
        }
    }

    private func tierRow(_ name: String, pct: Double, count: Int, color: Color) -> some View {
        HStack(spacing: 8) {
            Text(name)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(.black)
                .frame(width: 60, alignment: .leading)
            GeometryReader { geo in
                Rectangle().fill(color.opacity(0.18))
                Rectangle().fill(color)
                    .frame(width: geo.size.width * pct)
            }
            .frame(height: 14)
            .overlay(Rectangle().stroke(.black, lineWidth: 1.5))
            Text("\(Int(pct * 100))% · \(count)")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(Theme.textSec)
                .frame(width: 70, alignment: .trailing)
        }
    }

    private func personalityRow(id: String, count: Int, max: Int) -> some View {
        let label = ManifestStore.shared.manifest.personalities[id]?.label ?? id
        return HStack(spacing: 8) {
            Circle().fill(Theme.primary(for: id))
                .frame(width: 10, height: 10)
                .overlay(Circle().stroke(.black, lineWidth: 1.5))
            Text(label)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(.black)
                .frame(width: 110, alignment: .leading)
            GeometryReader { geo in
                Rectangle().fill(Theme.primary(for: id).opacity(0.25))
                Rectangle().fill(Theme.primary(for: id))
                    .frame(width: geo.size.width * Double(count) / Double(max))
            }
            .frame(height: 14)
            .overlay(Rectangle().stroke(.black, lineWidth: 1.5))
            Text("\(count)")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundColor(Theme.textSec)
                .frame(width: 36, alignment: .trailing)
        }
    }
}

// MARK: - Heatmap

struct HeatmapGrid: View {
    let days: [(day: Date, count: Int)]
    private let cols: Int = 10

    private var maxCount: Int { max(1, days.map(\.count).max() ?? 1) }

    private func color(for count: Int) -> Color {
        if count == 0 { return Color.black.opacity(0.06) }
        let t = Double(count) / Double(maxCount)
        return Theme.primary(for: "peter")
            .opacity(0.20 + 0.80 * t)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // 3 rows × 10 cols = 30 days
            VStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 4) {
                        ForEach(0..<cols, id: \.self) { col in
                            let idx = row * cols + col
                            if idx < days.count {
                                let entry = days[idx]
                                Rectangle()
                                    .fill(color(for: entry.count))
                                    .frame(height: 22)
                                    .overlay(Rectangle().stroke(.black, lineWidth: 1.2))
                                    .help("\(formattedDay(entry.day)) — \(entry.count) slaps")
                            } else {
                                Rectangle().fill(Color.clear).frame(height: 22)
                            }
                        }
                    }
                }
            }
            HStack {
                Text("less").font(.system(size: 9, weight: .medium))
                ForEach(0..<5, id: \.self) { i in
                    Rectangle()
                        .fill(Theme.primary(for: "peter").opacity(0.20 + Double(i) * 0.20))
                        .frame(width: 14, height: 10)
                        .overlay(Rectangle().stroke(.black, lineWidth: 1))
                }
                Text("more").font(.system(size: 9, weight: .medium))
                Spacer()
            }
            .foregroundColor(Theme.textTert)
        }
    }

    private func formattedDay(_ d: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f.string(from: d)
    }
}
