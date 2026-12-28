import 'dart:convert';
import 'dart:io';

/// Messages a real host and its launcher side sent, recorded in a fixture: every message each way as
/// its exact text, by scenario.
class RetroHostRecording {
  RetroHostRecording.read(String path) : _scenarios = _read(path);

  static Map<String, List<({String from, Map<String, Object?> message})>> _read(String path) {
    final file = jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
    return {
      for (final MapEntry(:key, :value) in file.entries)
        key: [
          for (final message in (value! as List<Object?>).cast<Map<String, Object?>>())
            (from: message['from']! as String, message: jsonDecode(message['raw']! as String) as Map<String, Object?>),
        ],
    };
  }

  final Map<String, List<({String from, Map<String, Object?> message})>> _scenarios;

  /// Every message of [scenario], in the order they went.
  List<({String from, Map<String, Object?> message})> messages(String scenario) =>
      _scenarios[scenario] ?? (throw ArgumentError.value(scenario, 'scenario', 'is not recorded'));

  /// The host's `welcome` in [scenario].
  Map<String, Object?> welcome(String scenario) =>
      messages(scenario).firstWhere((m) => m.from == 'host' && m.message['type'] == 'welcome').message;

  /// Each `call` of [method] the launcher sent in [scenario], with the host's reply to it.
  List<({Map<String, Object?> call, Map<String, Object?> reply})> calls(String scenario, String method) {
    final all = messages(scenario);
    return [
      for (final call in all)
        if (call.from == 'launcher' && call.message['type'] == 'call' && call.message['method'] == method)
          (
            call: call.message,
            reply: all
                .firstWhere(
                  (m) => m.from == 'host' && m.message['type'] == 'reply' && m.message['id'] == call.message['id'],
                )
                .message,
          ),
    ];
  }

  /// The results of the `status` calls of [scenario] that had a game, in order, as the host sent
  /// them.
  List<Map<String, Object?>> statusResults(String scenario) => [
    for (final exchange in calls(scenario, 'status'))
      if (exchange.reply['result'] case final Map<String, Object?> result) result,
  ];
}
