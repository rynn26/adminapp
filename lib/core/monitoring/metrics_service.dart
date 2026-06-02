/// Metrics service stub for Windows desktop compatibility.
///
/// The original implementation used prometheus_client which has an internal
/// `static late` variable (CollectorRegistry.defaultRegistry) that causes
/// LateInitializationError on Windows desktop.
///
/// This stub replaces it with a no-op implementation that is safe on all
/// platforms. Metrics are logged via AppLogger instead.
class MetricsService {
  static final MetricsService _instance = MetricsService._internal();
  factory MetricsService() => _instance;
  MetricsService._internal();

  // --- App Metric Loggers (No-op stubs) ---

  void logLogin(String status) {
    // No-op: metrics disabled on desktop
  }

  void setSessionActive(bool active) {
    // No-op: metrics disabled on desktop
  }

  void logUpload(String type) {
    // No-op: metrics disabled on desktop
  }

  void recordApiDuration(String endpoint, String method, double seconds) {
    // No-op: metrics disabled on desktop
  }

  void logError(String type, String action) {
    // No-op: metrics disabled on desktop
  }

  // --- MLOps Metric Loggers (No-op stubs) ---
  void logMlInference(String modelName, double seconds, double? accuracy,
      {bool successSize = true}) {
    // No-op: metrics disabled on desktop
  }
}
