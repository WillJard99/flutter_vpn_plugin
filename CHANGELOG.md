## 0.1.0

Initial release.

- `SingboxVpn`: `start` / `startOutbound` / `stop` / `statusStream` / `currentStatus` /
  `validateConfig` / `coreVersion` / `readLogs` / `clearLogs`.
- Pure-Dart `parseShareLink` / `parseSubscription` (vmess, vless+reality, trojan,
  shadowsocks, hysteria2, tuic; base64 / plain-links / sing-box-JSON subscriptions).
- `buildSingboxConfig` — full sing-box v1.13 config (TUN, typed DNS, route modes).
- Android: in-process `VpnService` running sing-box via libbox (automatic).
- iOS: `NETunnelProviderManager` bridge + PacketTunnel extension sources +
  `tool/add_extension_target.rb` one-time setup.
- Cores (`Libbox.xcframework` / `libbox.aar`) downloaded at build time from a release;
  build scripts under `scripts/`.
