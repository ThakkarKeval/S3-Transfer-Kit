import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:s3_transfer_kit/s3_transfer_kit.dart';

void main() {
  const partSize = 5 * 1024 * 1024;

  late Directory tempDir;
  late HttpServer server;
  late List<int> requestedParts;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('s3_multipart_fail_');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    requestedParts = [];
  });

  tearDown(() async {
    await server.close(force: true);
    await tempDir.delete(recursive: true);
  });

  void respond(int Function(int part) statusFor) {
    server.listen((request) async {
      final part = int.parse(request.uri.queryParameters['part']!);
      await request.drain<void>();
      request.response.statusCode = statusFor(part);
      request.response.headers.set('etag', '"etag$part"');
      await request.response.close();
    });
  }

  S3UploadTask start(int partCount) {
    final file = File('${tempDir.path}/file.bin');
    file.openSync(mode: FileMode.write)
      ..truncateSync(partCount * partSize)
      ..closeSync();

    return S3TransferKit().uploadMultipart(
      S3MultipartUploadRequest(
        filePath: file.path,
        maxConcurrentParts: 2,
        retryPolicy: const RetryPolicy(initialDelay: Duration.zero),
        provider: S3MultipartProvider.fromCallbacks(
          onInitiate: ({
            required filePath,
            required fileLength,
            required contentType,
            customHeaders = const {},
          }) async => 'upload',
          onGetPartUrl:
              ({
                required uploadId,
                required partNumber,
                required partLength,
              }) async {
                requestedParts.add(partNumber);
                return Uri.parse(
                  'http://127.0.0.1:${server.port}/?part=$partNumber',
                );
              },
          onComplete: ({required uploadId, required parts}) async =>
              const S3UploadResult(bytesTransferred: 0),
          onAbort: ({required uploadId}) async {},
        ),
      ),
    );
  }

  test('stops starting parts after one fails', () async {
    respond((part) => part == 1 ? 400 : 200);

    await expectLater(start(6).result, throwsA(isA<TransferException>()));

    expect(requestedParts.length, lessThan(6));
  });

  test('requests a fresh URL when a part URL is rejected', () async {
    var rejected = false;
    respond((part) {
      if (rejected) return 200;
      rejected = true;
      return 403;
    });

    await start(1).result;

    expect(requestedParts, [1, 1]);
  });

  test('raises the part size to stay within 10,000 parts', () {
    const hundredGiB = 100 * 1024 * 1024 * 1024;
    final size = MultipartUploadCoordinator.partSizeFor(hundredGiB, partSize);

    expect((hundredGiB / size).ceil(), lessThanOrEqualTo(10000));
    expect(
      MultipartUploadCoordinator.partSizeFor(partSize, partSize),
      partSize,
    );
  });
}
