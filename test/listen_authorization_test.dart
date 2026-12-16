import 'dart:convert';
import 'dart:io';

import 'package:ntfy_dart/ntfy_dart.dart';
import 'package:test/test.dart';

/// Verifies that listen methods send the Authorization header, using a local
/// HTTP server instead of a real ntfy server.
void main() {
  late HttpServer server;
  late NtfyClient client;
  String? seenAuthorization;
  Uri? seenUri;

  setUp(() async {
    seenAuthorization = null;
    seenUri = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      seenAuthorization = request.headers.value('authorization');
      seenUri = request.uri;
      if (request.uri.path.endsWith('/raw')) {
        request.response.write('hello\n');
      } else {
        request.response.write('${jsonEncode({
              'id': 'abc123',
              'time': 1700000000,
              'event': 'message',
              'topic': 'test',
              'message': 'hello',
            })}\n');
      }
      await request.response.close();
    });
    client =
        NtfyClient(basePath: Uri.parse('http://127.0.0.1:${server.port}/'));
  });

  tearDown(() async {
    client.close();
    await server.close(force: true);
  });

  test('getMessageStream sends authorization header', () async {
    final stream = await client
        .getMessageStream(['test'], authorization: 'Bearer test-token');
    final message = await stream.first;

    expect(message.message, 'hello');
    expect(seenAuthorization, 'Bearer test-token');
    expect(seenUri?.path, '/test/json');
  });

  test('getRawStream sends authorization header', () async {
    final stream =
        await client.getRawStream(['test'], authorization: 'Bearer test-token');
    final message = await stream.first;

    expect(message, 'hello\n');
    expect(seenAuthorization, 'Bearer test-token');
    expect(seenUri?.path, '/test/raw');
  });

  test('pollMessages sends authorization header', () async {
    final messages =
        await client.pollMessages(['test'], authorization: 'Bearer test-token');

    expect(messages.single.message, 'hello');
    expect(seenAuthorization, 'Bearer test-token');
    expect(seenUri?.path, '/test/json');
    expect(seenUri?.queryParameters['poll'], '1');
  });

  test('no authorization header is sent when not given', () async {
    final messages = await client.pollMessages(['test']);

    expect(messages.single.message, 'hello');
    expect(seenAuthorization, isNull);
  });
}
