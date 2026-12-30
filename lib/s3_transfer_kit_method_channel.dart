import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 's3_transfer_kit_platform_interface.dart';
import 'src/messages.g.dart';

/// An implementation of [S3TransferKitPlatform] that uses Pigeon.
class MethodChannelS3TransferKit extends S3TransferKitPlatform {
  /// Constructs a [MethodChannelS3TransferKit].
  MethodChannelS3TransferKit({@visibleForTesting S3TransferKitHostApi? hostApi})
    : _hostApi = hostApi ?? S3TransferKitHostApi();

  final S3TransferKitHostApi _hostApi;

  @override
  Future<String?> getPlatformVersion() =>
      _orIfUnavailable(_hostApi.getPlatformVersion, null);

  @override
  Future<bool> isBackgroundTransferSupported() =>
      _orIfUnavailable(_hostApi.isBackgroundTransferSupported, false);

  // Windows and Linux register no host API, which surfaces as 'channel-error'.
  Future<T> _orIfUnavailable<T>(Future<T> Function() call, T fallback) async {
    try {
      return await call();
    } on PlatformException catch (e) {
      if (e.code != 'channel-error') rethrow;
      return fallback;
    }
  }
}
