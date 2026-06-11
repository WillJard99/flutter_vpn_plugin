import 'dart:convert';

import 'package:vpn_plugin/vpn_plugin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseShareLink produces a sing-box outbound', () {
    final ob = parseShareLink(
      'trojan://password123@1.2.3.4:443?sni=example.com&type=tcp#node',
    );
    expect(ob, isNotNull);
    expect(ob!['type'], 'trojan');
    expect(ob['server'], '1.2.3.4');
    expect(ob['server_port'], 443);
  });

  test('parseSubscription handles a sing-box JSON subscription', () {
    const sub = '{"outbounds":['
        '{"type":"selector","tag":"s","outbounds":["a"]},'
        '{"type":"vmess","tag":"n","server":"1.2.3.4","server_port":443,"uuid":"u"},'
        '{"type":"direct","tag":"direct"}]}';
    final nodes = parseSubscription(sub);
    expect(nodes.length, 1);
    expect(nodes.first['type'], 'vmess');
  });

  test('buildSingboxConfig wraps an outbound into a valid structure', () {
    final ob = parseShareLink('ss://YWVzLTI1Ni1nY206cGFzc3dvcmQ@1.2.3.4:8388#ss')!;
    final cfg = jsonDecode(buildSingboxConfigJson(ob)) as Map<String, dynamic>;
    expect(cfg.containsKey('inbounds'), isTrue);
    expect(cfg.containsKey('route'), isTrue);
    final outbounds = cfg['outbounds'] as List;
    expect(outbounds.any((o) => o['tag'] == 'proxy'), isTrue);
  });
}
