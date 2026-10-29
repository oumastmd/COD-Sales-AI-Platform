// The API of the end-to-end scenario (apps/api/test/e2e/e2e-server.test.ts) for the live audit tests: the whole API on the local
// database with a scripted model (nothing goes to OpenAI) and a fake Meta. Customers write through its webhook.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class LiveApi {
  LiveApi._(this._process, this.base, this._output);

  final Process _process;
  final String base;
  final StringBuffer _output;

  /// Starts the API (about ten seconds) and waits until it listens.
  static Future<LiveApi> start() async {
    final apiDir = Directory('${Directory.current.path}/../api').absolute.path;
    final portFile = File('${Directory.systemTemp.path}/cod-live-${DateTime.now().microsecondsSinceEpoch}.port');
    final process = await Process.start(
      'node',
      ['node_modules/vitest/vitest.mjs', 'run', 'test/e2e/e2e-server.test.ts'],
      workingDirectory: apiDir,
      environment: {...Platform.environment, 'E2E_SERVER': '1', 'E2E_PORT_FILE': portFile.path},
    );
    final output = StringBuffer();
    process.stdout.transform(utf8.decoder).listen(output.write);
    process.stderr.transform(utf8.decoder).listen(output.write);
    final end = DateTime.now().add(const Duration(seconds: 120));
    while (!(portFile.existsSync() && portFile.readAsStringSync().isNotEmpty)) {
      if (DateTime.now().isAfter(end)) {
        process.kill();
        fail('The API did not start.\n$output');
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    final port = portFile.readAsStringSync();
    portFile.deleteSync();
    return LiveApi._(process, 'http://127.0.0.1:$port', output);
  }

  /// Stops the API and everything vitest started for it (the worker survives the launcher and would keep taking the jobs of the
  /// next test's customers).
  Future<void> stop() async {
    await _killTree(_process.pid);
    await _process.exitCode.timeout(const Duration(seconds: 10), onTimeout: () => -1);
  }

  static Future<void> _killTree(int pid) async {
    final children = (await Process.run('pgrep', ['-P', '$pid'])).stdout.toString().split('\n').map(int.tryParse).whereType<int>();
    for (final child in children) {
      await _killTree(child);
    }
    Process.killPid(pid);
  }

  String get log => _output.toString();

  Future<Map<String, dynamic>> control(String method, String path, [Object? body]) async {
    final request = http.Request(method, Uri.parse('$base/__e2e$path'))..headers['content-type'] = 'application/json';
    if (body != null) request.body = jsonEncode(body);
    final response = await http.Response.fromStream(await request.send());
    expect(response.statusCode, lessThan(300), reason: response.body);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// The replies the scripted model will give, one per model call.
  Future<void> script(List<Map<String, dynamic>> replies) => control('POST', '/script', replies);

  /// A customer writes to the shop's WhatsApp number (a real customer takes longer than a second to answer).
  Future<void> customerWrites(String from, String text) async {
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    await control('POST', '/customer', {'from': from, 'text': text});
  }

  Future<Map<String, dynamic>> state() => control('GET', '/state');

  Future<List<dynamic>> sentToMeta() async => (await state())['sent'] as List<dynamic>;

  static Map<String, dynamic> say(String text) => {'text': text, 'usage': {'input': 3000, 'cached': 0, 'output': 30}};

  static Map<String, dynamic> call(String name, Map<String, dynamic> input) => {
    'toolCalls': [
      {'name': name, 'input': input},
    ],
    'usage': {'input': 3000, 'cached': 0, 'output': 30},
  };
}
