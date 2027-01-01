import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// 测试用本地 HTTP 录制服务：多个 Agent 测试共用，避免各写一套 socket 桩。
class AgentRecordedRequest {
  final String method;
  final String path;
  final Map<String, String> headers;
  final Map<String, dynamic> body;

  const AgentRecordedRequest({
    required this.method,
    required this.path,
    required this.headers,
    required this.body,
  });
}

class AgentTestServer {
  final HttpServer _server;
  final FutureOr<Map<String, dynamic>> Function(AgentRecordedRequest request)?
  handler;

  final List<AgentRecordedRequest> requests = <AgentRecordedRequest>[];

  AgentTestServer._(this._server, this.handler) {
    _server.listen(_serve, onError: (_) {});
  }

  static Future<AgentTestServer> start({
    FutureOr<Map<String, dynamic>> Function(AgentRecordedRequest request)?
    handler,
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    return AgentTestServer._(server, handler);
  }

  String get endpoint => 'http://127.0.0.1:${_server.port}';

  List<Map<String, dynamic>> get messageBodies => <Map<String, dynamic>>[
    for (final r in requests)
      if (r.path.endsWith('/v1/agent/message')) r.body,
  ];

  List<Map<String, dynamic>> get confirmBodies => <Map<String, dynamic>>[
    for (final r in requests)
      if (r.path.endsWith('/v1/agent/confirm')) r.body,
  ];

  List<Map<String, dynamic>> get llmBodies => <Map<String, dynamic>>[
    for (final r in requests)
      if (r.path.endsWith('/chat/completions')) r.body,
  ];

  List<AgentRecordedRequest> get remoteRequests => <AgentRecordedRequest>[
    for (final r in requests)
      if (r.path.contains('/v1/agent/')) r,
  ];

  Future<void> close() => _server.close(force: true);

  Future<void> _serve(HttpRequest request) async {
    final raw = await utf8.decoder.bind(request).join();
    Map<String, dynamic> body = <String, dynamic>{};
    if (raw.trim().isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) body = Map<String, dynamic>.from(decoded);
    }
    final headers = <String, String>{};
    request.headers.forEach((name, values) {
      headers[name.toLowerCase()] = values.join(',');
    });
    final recorded = AgentRecordedRequest(
      method: request.method,
      path: request.uri.path,
      headers: headers,
      body: body,
    );
    requests.add(recorded);

    Map<String, dynamic> payload;
    if (handler != null) {
      try {
        payload = await handler!(recorded);
      } catch (e) {
        request.response
          ..statusCode = HttpStatus.internalServerError
          ..headers.set(
            HttpHeaders.contentTypeHeader,
            'application/json; charset=utf-8',
          )
          ..add(utf8.encode(jsonEncode(<String, String>{'error': '$e'})));
        await request.response.close();
        return;
      }
    } else if (recorded.path.endsWith('/v1/agent/confirm')) {
      payload = <String, dynamic>{
        'events': <Map<String, dynamic>>[
          <String, dynamic>{'type': 'message', 'text': '默认确认结果'},
        ],
      };
    } else {
      final sid = recorded.body['sessionId']?.toString() ?? '';
      payload = <String, dynamic>{
        'sessionId': sid.isNotEmpty ? sid : 'srv_session_1',
        'events': <Map<String, dynamic>>[
          <String, dynamic>{
            'type': 'message',
            'text': '默认回复：${recorded.body['text'] ?? ''}',
          },
        ],
      };
    }

    request.response
      ..statusCode = HttpStatus.ok
      ..headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      )
      ..add(utf8.encode(jsonEncode(payload)));
    await request.response.close();
  }
}
