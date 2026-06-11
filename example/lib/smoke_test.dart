// Minimal smoke test for vpn_plugin.
//
// Run with:  flutter run -t lib/smoke_test.dart
//
// It exercises the whole stack WITHOUT needing a real proxy server:
//   1. coreVersion()        -> proves the native sing-box core is embedded and
//                              the method channel is reachable.
//   2. parseShareLink + buildSingboxConfigJson + validateConfig()
//                           -> proves the pure-Dart config generator produces
//                              a config the embedded core actually accepts.
//   3. start()/stop()       -> optional: drives the real VPN tunnel (needs a
//                              working node in the link field + user consent).
//
// On Android, steps 1 & 2 are backed by real Libbox.version()/checkConfig().
// On iOS they are stubbed in the app process (the core runs in the tunnel
// extension), so step 3 is the meaningful test there.

import 'package:flutter/material.dart';
import 'package:vpn_plugin/vpn_plugin.dart';

// A structurally valid shadowsocks link (aes-256-gcm:password@1.2.3.4:8388).
// It is NOT a real server — it only needs to be well-formed so the core accepts
// the generated config during validation.
const _sampleLink = 'ss://YWVzLTI1Ni1nY206cGFzc3dvcmQ@1.2.3.4:8388#smoke-test';

void main() => runApp(const SmokeTestApp());

class SmokeTestApp extends StatelessWidget {
  const SmokeTestApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'singbox smoke test',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const SmokeTestPage(),
      );
}

class SmokeTestPage extends StatefulWidget {
  const SmokeTestPage({super.key});

  @override
  State<SmokeTestPage> createState() => _SmokeTestPageState();
}

class _SmokeTestPageState extends State<SmokeTestPage> {
  final _vpn = SingboxVpn();
  final _link = TextEditingController(text: _sampleLink);

  String _version = '…';
  _Check _parse = const _Check.pending();
  _Check _validate = const _Check.pending();
  VpnState _state = VpnState.disconnected;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _vpn.statusStream().listen((s) => setState(() {
          _state = s.state;
          _statusMessage = s.message;
        }));
    _runChecks();
  }

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  Future<void> _runChecks() async {
    setState(() {
      _version = '…';
      _parse = const _Check.pending();
      _validate = const _Check.pending();
    });

    // 1. Core version — proves native core + channel are wired up.
    final version = await _vpn.coreVersion();

    // 2. Parse the link into a sing-box outbound.
    final outbound = parseShareLink(_link.text.trim());
    if (outbound == null) {
      setState(() {
        _version = version;
        _parse = const _Check.fail('无法解析该分享链接');
      });
      return;
    }

    // 3. Build a full config and ask the embedded core to validate it.
    final configJson = buildSingboxConfigJson(outbound);
    final error = await _vpn.validateConfig(configJson);

    setState(() {
      _version = version;
      _parse = _Check.ok('已解析为 ${outbound['type']} 出站 → ${outbound['server']}:${outbound['server_port']}');
      _validate = error == null
          ? const _Check.ok('核心接受了生成的配置')
          : _Check.fail(error);
    });
  }

  Future<void> _toggleTunnel() async {
    if (_state.isActive) {
      await _vpn.stop();
      return;
    }
    final outbound = parseShareLink(_link.text.trim());
    if (outbound == null) {
      _snack('无法解析该链接');
      return;
    }
    try {
      await _vpn.startOutbound(outbound);
    } catch (e) {
      _snack('启动失败：$e');
    }
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('vpn_plugin 冒烟测试')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Tile(
            label: '① 核心版本 (coreVersion)',
            status: _version == '…'
                ? const _Check.pending()
                : (_version == '-' || _version == '?'
                    ? _Check.fail('核心未返回版本（原生未链接？）')
                    : _Check.ok('原生核心已嵌入')),
            child: Text(_version, style: const TextStyle(fontFamily: 'monospace')),
          ),
          _Tile(
            label: '② 解析分享链接 (parseShareLink)',
            status: _parse,
          ),
          _Tile(
            label: '③ 校验生成的配置 (validateConfig)',
            status: _validate,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _link,
            minLines: 2,
            maxLines: 4,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              labelText: '分享链接 (vless:// / vmess:// / trojan:// / ss:// …)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _runChecks,
            icon: const Icon(Icons.refresh),
            label: const Text('重新运行检查'),
          ),
          const Divider(height: 32),
          Text(
            '隧道状态：${_state.name}'
            '${_statusMessage != null ? '\n$_statusMessage' : ''}',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _state.isBusy ? null : _toggleTunnel,
            icon: Icon(_state.isActive ? Icons.stop : Icons.play_arrow),
            label: Text(_state.isActive ? '断开隧道' : '连接隧道（需要真实节点）'),
          ),
          const SizedBox(height: 8),
          const Text(
            '提示：检查 ①②③ 全绿即表示插件已正确接入。隧道连接需要填入真实可用的节点。',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

/// Result of one smoke-test step.
class _Check {
  final _CheckState state;
  final String? message;
  const _Check.pending() : state = _CheckState.pending, message = null;
  const _Check.ok(this.message) : state = _CheckState.ok;
  const _Check.fail(this.message) : state = _CheckState.fail;
}

enum _CheckState { pending, ok, fail }

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.status, this.child});

  final String label;
  final _Check status;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (status.state) {
      _CheckState.pending => (Icons.hourglass_empty, Colors.grey),
      _CheckState.ok => (Icons.check_circle, Colors.green),
      _CheckState.fail => (Icons.cancel, Colors.red),
    };
    return Card(
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: child ??
            (status.message == null ? null : Text(status.message!)),
        isThreeLine: status.message != null && status.message!.length > 40,
      ),
    );
  }
}
