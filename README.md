# Gateway Scout · Swift ranking experiment

A 1 ms response can come from a gateway whose reliability record is two days out of date. Should that gateway outrank one with a fresh high rating and 50 ms latency?

The [ranking module](GatewayMetrics.swift) separates eligibility from speed. The recommended order favors fresh high and medium ratings. A missing latency measurement leaves reliability intact. Offline nodes sort last in the recommended view. Sorting by ping alone intentionally gives a different result.

## Run the example

On macOS with Swift 6, compile and run the [five synthetic observations](main.swift).

```sh
swiftc GatewayMetrics.swift main.swift -o scout
./scout
```

Preconditions check freshness, invalid uptime, negative or non-finite latency, missing uptime and latency, and ordering. Ping measurements use the same freshness window as gateway metadata; a stale or future-dated result is treated as unknown latency. The score weights are heuristic. The example does not contact gateways, configure a VPN or infer anonymity from latency.

Extracted and adapted from my macOS gateway picker patch for [Nym VPN](https://github.com/nymtech/nym-vpn-client). This standalone example excludes the network probe and app UI. See the [GPLv3 license](LICENSE).
