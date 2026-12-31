import Foundation
enum GatewaySort: String, CaseIterable, Identifiable {
    case location = "Location"
    case recommended = "Recommended"
    case ping = "Ping"
    case reliability = "Reliability"
    case uptime = "24h uptime"

    var id: Self { self }
}

enum GatewayReliability: Int, CaseIterable, Sendable {
    case high, medium, low, offline

    var title: String {
        switch self {
        case .high: "High"
        case .medium: "Medium"
        case .low: "Low"
        case .offline: "Offline"
        }
    }
}

struct GatewayMetrics {
    let reliability: GatewayReliability?
    let uptime: Double?
    let ping: GatewayPing.Result?

    init(reliability: GatewayReliability?, uptime: Double?, ping: GatewayPing.Result?, updated: Date?) {
        let now = Date()
        let isFresh: (Date?) -> Bool = { date in
            date.map { (-300...172_800).contains(now.timeIntervalSince($0)) } ?? false
        }
        let metadataFresh = isFresh(updated)
        self.reliability = metadataFresh ? reliability : nil
        self.uptime = metadataFresh ? uptime.flatMap { (0...1).contains($0) ? $0 : nil } : nil
        self.ping = ping.flatMap { isFresh($0.measuredAt) ? $0 : nil }
    }

    var uptimeLabel: String {
        uptime?.formatted(.percent.precision(.fractionLength(0...1))) ?? "—"
    }

    var summary: String {
        "\(ping?.label ?? "—") · \(reliability?.title ?? "—") · \(uptimeLabel) uptime"
    }

    var canRecommend: Bool {
        reliability == .high || reliability == .medium
    }

    func sortKey(for sort: GatewaySort) -> [Double] {
        let grade = Double(reliability?.rawValue ?? 4)
        let uptimeRank = -(uptime ?? -1)
        let latency = ping?.milliseconds ?? .infinity
        switch sort {
        case .location: return []
        case .reliability: return [grade, uptimeRank, latency]
        case .uptime: return [uptimeRank, grade, latency]
        case .ping: return [latency, grade, uptimeRank]
        case .recommended:
            // Prefer reliable nodes with recent observations and useful latency.
            // A missed ICMP response is an unknown latency, not a failed VPN check.
            let tier = reliability == .offline ? 3.0 : (canRecommend ? 0.0 : 2.0)
            let latencyCost = min(latency, 400)
            // Unknown uptime is treated like 0%, not better than a full uptime.
            let uptimeCost = (1 - (uptime ?? 0)) * 250
            let score = grade * 125 + uptimeCost + latencyCost
            return [tier, score, grade, uptimeRank, latency]
        }
    }
}

enum GatewayPing {
    struct Target: Hashable, Sendable {
        let address: String
        var tcpPort: UInt16?
    }

    struct Result: Sendable {
        let target: Target
        let milliseconds: Double?
        let measuredAt: Date

        init(target: Target, milliseconds: Double?, measuredAt: Date) {
            self.target = target
            self.milliseconds = milliseconds.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
            self.measuredAt = measuredAt
        }

        var label: String {
            guard let milliseconds else { return target.tcpPort == nil ? "No reply" : "No TCP reply" }
            let value = milliseconds.formatted(.number.precision(.fractionLength(0...1)))
            return target.tcpPort == nil ? "\(value) ms" : "\(value) ms TCP"
        }
}
}
