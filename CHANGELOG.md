## 0.1.2

### Fixes
- Android, iOS and macOS plugin code compiles again (Pigeon callbacks on Android, method visibility on Apple platforms).
- Uploads, multipart parts and downloads now apply backpressure, so memory stays bounded on slow networks or disks.
- SigV4 signing works for object keys containing spaces, non-ASCII or reserved characters.
- `FileTransferStore` no longer fails on concurrent saves of the same record.
- Android native downloads are staged in a temporary file and never leave a partial destination file.
- Multipart: no new parts start after a failure, rejected part URLs are refreshed, and part size grows to stay within 10,000 parts.
- `TransferQueue.dispose()` cancels outstanding tasks. Finished tasks are released, so `getTask` returns `null` for them.
- Multiple `S3TransferKit` instances no longer lose each other's native callbacks.
- Windows and Linux report no background support instead of throwing.
- iOS and macOS invalidate each `URLSession` once its transfer finishes.

### Documentation
- Described the limits of native background transfers and added platform setup steps.

## 0.1.1

Maintenance release addressing platform compatibility, documentation accuracy, and web resilience:

### Platform & WASM Compatibility
- **WASM Decoupling in Retry Classifier:** Decoupled `RetryClassifier` from direct `dart:io` imports using conditional imports (`dart.library.io`), enabling clean exception classification across both IO and non-IO environments.
- **Pure Dart Authorization Headers:** Replaced `dart:io` `HttpHeaders` references in `S3Authorization` with pure string constants to prevent secondary WASM blockers.
- **Platform Alignment:** Verified native bounded-memory streaming (Android `HttpURLConnection` thread pool, iOS/macOS `URLSession`) and updated platform declarations to accurately target supported native platforms (Android, iOS, macOS, Windows, Linux).

### Documentation
- **Multipart Example Scoping:** Fixed `fileLength` scoping in `README.md` multipart upload quickstart.
- **Testing Section Removal:** Removed the redundant testing section from `README.md`.
- **Accurate Background Execution Guarantees:** Clarified native execution models (Android background worker thread pool, iOS/macOS `URLSession`) across documentation.

### Example Application
- **Web Resilience:** Added platform-adaptive guards (`kIsWeb`) in the example dashboard to prevent runtime crashes when running on WebAssembly or Web browsers, displaying informative user notices for native-only filesystem operations.

## 0.1.0

Initial production-grade release of `s3_transfer_kit`, featuring:

### Core Transfers
- **Streaming Uploads:** Bounded-memory chunked streaming over HTTP `PUT` with resident heap overhead under 32MB regardless of file size.
- **Atomic Downloads:** Two-phase staging with `.tmp` files and atomic rename on completion, safe directory creation, and automatic temp cleanup on error.
- **Progress Tracking:** Monotonic byte and fractional progress calculation via immutable `TransferProgress` updates.
- **Cancellation:** In-flight cooperative cancellation through `CancellationToken` with active socket abort.

### Concurrency & Queue Management
- **Managed Transfer Queue:** Concurrency limiter (`TransferQueueConfiguration.maxConcurrentTransfers`) preventing connection exhaustion.
- **Priority Scheduling:** `TransferPriority` (`high`, `normal`, `low`) with stable FIFO ordering for identical priorities.
- **Queue Controls:** Task-level and queue-level pause, resume, cancel, and observable broadcast snapshot streams (`TransferQueueSnapshot`).

### Resilient Retry & Fault Tolerance
- **Configurable Retry Policies:** `RetryPolicy.standard` with exponential backoff and randomized full jitter to eliminate thundering herd contention.
- **Error Classification:** `RetryClassifier` classifying transient socket drops, connection timeouts, and HTTP 5xx/429 errors vs. non-retryable 4xx errors.
- **Fail-Fast Mode:** Opt-in `RetryPolicy.none` to allow applications to block or prompt immediate manual re-uploads.

### S3 Multipart Uploads
- **S3 Spec Compliant:** Strict 5MB minimum part size enforcement with logical zero-copy file slicing.
- **Parallel Part Streaming:** Bounded concurrent workers (`maxConcurrentParts`) with independent part-level retries.
- **Cost Protection:** Automatic `abortMultipartUpload` calls on permanent failures or cancellations to prevent orphaned cloud storage fees.
- **Flexible Provider Hooks:** `S3MultipartProvider` contract and `S3MultipartProvider.fromCallbacks` for seamless backend coordination.

### Persistent Transfer Recovery
- **Zero-Dependency Persistence:** Lightweight `TransferStore` abstraction with atomic `FileTransferStore` and `InMemoryTransferStore`.
- **Automatic Resume:** Skips already-completed parts on process restart, resumes aggregate byte progress smoothly, and verifies source file integrity.
- **Orphaned Cleanup:** Automated `cleanOrphanedTransfers` for stale records and abandoned multipart uploads.

### Native Background Execution
- **Opt-In Background Execution:** Transfers execute foreground-only by default, routing to native background services only when requested via `TransferExecutionMode.allowBackground`.
- **Pigeon Platform Channels:** Type-safe messaging interface across Dart, Android (Kotlin), iOS (Swift), and macOS (Swift).
- **Graceful Fallback:** Automatic fallback to in-process foreground transfers on platforms without native background support.

### Multi-Provider & Credential Management
- **Pure Dart SigV4 Signer:** Full AWS SigV4 request signing using HMAC-SHA256 and `UNSIGNED-PAYLOAD` streaming.
- **Dual Authentication:** Presigned URLs or dynamic AWS Cognito/STS credentials (`S3Authorization.cognito`, `S3Authorization.sigV4`).
- **Turnkey S3 Profiles:** Preconfigured endpoints, regions, and path styles for AWS S3, Cloudflare R2, MinIO, Wasabi, and Backblaze B2 via `S3ProviderProfile`.
- **Credential Renewal:** Preemptive expiration buffer checks and reactive token renewal on `403` / `ExpiredToken` errors.
