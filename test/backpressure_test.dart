import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:s3_transfer_kit/s3_transfer_kit.dart';
import 'package:s3_transfer_kit/src/network/http_streaming_transport.dart';

void main() {
  late Directory tempDir;
  late ServerSocket server;
  final sockets = <Socket>[];

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('s3_backpressure_test_');
    // Accepts connections but never reads the request body.
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    server.listen(sockets.add);
  });

  tearDown(() async {
    for (final socket in sockets) {
      socket.destroy();
    }
    sockets.clear();
    await server.close();
    await tempDir.delete(recursive: true);
  });

  test('a stalled server stops the file read and can be cancelled', () async {
    const fileLength = 128 * 1024 * 1024;
    final file = File('${tempDir.path}/large.bin');
    file.openSync(mode: FileMode.write)
      ..truncateSync(fileLength)
      ..closeSync();

    var bytesRead = 0;
    final token = CancellationToken();
    final upload = HttpStreamingTransport().upload(
      S3UploadRequest.fromPresignedUrl(
        filePath: file.path,
        uploadUrl: Uri.parse('http://127.0.0.1:${server.port}/object'),
        cancellationToken: token,
      ),
      onProgress: (p) => bytesRead = p.bytesTransferred,
      onStatusChanged: (_) {},
    );
    final outcome = expectLater(
      upload,
      throwsA(
        isA<TransferException>().having(
          (e) => e.code,
          'code',
          TransferErrorCode.cancelled,
        ),
      ),
    );

    await Future<void>.delayed(const Duration(seconds: 2));
    expect(bytesRead, lessThan(fileLength ~/ 2));

    token.cancel('stop');
    await outcome.timeout(const Duration(seconds: 5));
  });
}
