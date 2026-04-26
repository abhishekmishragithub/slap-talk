import Foundation

// Calls Smallest's Pulse STT to transcribe a WAV file, then classifies
// the transcript into one of the talk-back response categories.
enum TalkBack {

    static let endpoint = URL(
        string: "https://api.smallest.ai/waves/v1/pulse/get_text")!

    /// Send a WAV at `wavURL` to Pulse STT. Returns a transcription string
    /// or nil on any failure / empty result.
    static func transcribe(_ wavURL: URL) async -> String? {
        guard let key = loadAPIKey() else { return nil }
        guard let body = try? Data(contentsOf: wavURL) else { return nil }

        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        req.setValue("audio/wav", forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        req.timeoutInterval = 8

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
                return nil
            }
            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let transcript = json["transcription"] as? String {
                let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? nil : trimmed
            }
        } catch {
            print("[talkback] STT error: \(error)")
        }
        return nil
    }

    /// Map a transcription to one of the four response buckets.
    /// Order matters — apology check before defensive (catches "sorry, shut up").
    static func classify(_ text: String) -> String {
        let t = text.lowercased()
        if Self.contains(t, ["sorry", "apolog", "my bad", "didn't mean", "didnt mean", "forgive"]) {
            return "tb_apology"
        }
        if Self.contains(t, ["shut up", "shut it", "be quiet", "stop talking", "shush", "stfu", "quiet"]) {
            return "tb_defensive"
        }
        if Self.contains(t, ["love you", "thanks", "thank you", "appreciate", "you're great", "youre great",
                              "good job", "love this", "amazing", "awesome", "you rock"]) {
            return "tb_compliment"
        }
        return "tb_generic"
    }

    private static func contains(_ text: String, _ needles: [String]) -> Bool {
        for n in needles where text.contains(n) { return true }
        return false
    }

    /// Reads SMALLEST_API_KEY from env or one of the project .env.local files.
    private static func loadAPIKey() -> String? {
        if let k = ProcessInfo.processInfo.environment["SMALLEST_API_KEY"] { return k }
        let candidates = [
            "/Users/tunejedi/Projects/smallest_work/.env.local",
            "/Users/tunejedi/Projects/smallest_work/slap-talk/.env.local",
        ]
        for path in candidates {
            if let s = try? String(contentsOfFile: path) {
                for line in s.components(separatedBy: .newlines) {
                    if line.hasPrefix("SMALLEST_API_KEY=") {
                        let v = line.dropFirst("SMALLEST_API_KEY=".count)
                            .trimmingCharacters(in: CharacterSet(charactersIn: "\"' \t"))
                        if !v.isEmpty { return String(v) }
                    }
                }
            }
        }
        // Bundle resource fallback
        if let p = Bundle.main.path(forResource: ".env", ofType: "local"),
           let s = try? String(contentsOfFile: p) {
            for line in s.components(separatedBy: .newlines) where line.hasPrefix("SMALLEST_API_KEY=") {
                let v = line.dropFirst("SMALLEST_API_KEY=".count)
                    .trimmingCharacters(in: CharacterSet(charactersIn: "\"' \t"))
                if !v.isEmpty { return String(v) }
            }
        }
        return nil
    }
}
