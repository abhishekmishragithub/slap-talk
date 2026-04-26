import Foundation
import os

// os_log-backed logger so diagnostic messages show up in `log stream`.
// (Plain `print()` doesn't surface there — that was the gotcha.)
enum Log {
    static let app = Logger(subsystem: "ai.smallest.slaptalk", category: "app")
}
