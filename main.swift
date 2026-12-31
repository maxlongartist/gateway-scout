import Foundation

func sample(_ grade: GatewayReliability?, _ uptime: Double?, _ latency: Double?,
            _ age: TimeInterval = 0, pingAge: TimeInterval = 0) -> GatewayMetrics {
    let target = GatewayPing.Target(address: "example.invalid")
    let ping = GatewayPing.Result(target: target, milliseconds: latency,
                                  measuredAt: Date().addingTimeInterval(-pingAge))
    return GatewayMetrics(reliability: grade, uptime: uptime, ping: ping,
                          updated: Date().addingTimeInterval(-age))
}

let fresh = sample(.high, 0.99, 50)
let fast = sample(.low, 0.5, 5)
let stale = sample(.high, 1, 1, 200000)
let unknown = sample(.medium, 0.95, nil)
let offline = sample(.offline, 0, 1)
let candidates = [fast, stale, offline, unknown, fresh]
func ranked(_ order: GatewaySort) -> [GatewayMetrics] {
    candidates.sorted { $0.sortKey(for: order).lexicographicallyPrecedes($1.sortKey(for: order)) }
}
precondition(stale.reliability == nil && stale.uptime == nil)
precondition(unknown.canRecommend)
precondition(sample(.high, 1.1, 10).uptime == nil)
precondition(!sample(.high, 1, 10, -600).canRecommend)
precondition(ranked(.recommended).first?.reliability == .high)
precondition(ranked(.recommended).last?.reliability == .offline)
precondition(
    sample(.high, nil, 10).sortKey(for: .recommended)[1]
        == sample(.high, 0, 10).sortKey(for: .recommended)[1])
precondition(
    sample(.high, nil, 10).sortKey(for: .recommended)
        .lexicographicallyPrecedes(sample(.low, 1, 10).sortKey(for: .recommended)))
precondition(ranked(.ping).last?.ping?.milliseconds == nil)
precondition(sample(.high, 0.99, -5).ping?.milliseconds == nil)
precondition(sample(.high, 0.99, .nan).ping?.milliseconds == nil)
precondition(sample(.high, 0.99, .infinity).ping?.milliseconds == nil)
precondition(sample(.high, 0.99, -5).summary.hasPrefix("No reply"))
precondition(sample(.high, 0.99, 5, 0, pingAge: 200_001).ping?.milliseconds == nil)
precondition(sample(.high, 0.99, 5, 0, pingAge: -301).ping?.milliseconds == nil)
precondition(sample(.high, 0.99, 5, 0, pingAge: 100).ping?.milliseconds == 5)
precondition(sample(.high, 0.99, 5, 0, pingAge: 200_001).summary.hasPrefix("—"))
for gateway in ranked(.recommended) { print(gateway.summary) }
