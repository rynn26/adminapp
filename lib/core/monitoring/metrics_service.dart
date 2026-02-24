import 'dart:async';
import 'package:prometheus_client/prometheus_client.dart';
import 'package:prometheus_client/format.dart' as format;
import 'package:http/http.dart' as http;
import '../config/env_config.dart';

/// Service for collecting and pushing metrics to Prometheus Pushgateway.
/// 
/// Enhanced with MLOps capabilities to track model performance.
class MetricsService {
  static final MetricsService _instance = MetricsService._internal();
  factory MetricsService() => _instance;

  MetricsService._internal() {
    _registerMetrics();
  }

  final CollectorRegistry _registry = CollectorRegistry.defaultRegistry;
  
  // App Metrics
  late final Counter _loginCounter;
  late final Counter _uploadCounter;
  late final Histogram _apiDuration;
  late final Counter _errorCounter;
  late final Gauge _activeSessions;

  // MLOps Metrics
  late final Gauge _mlModelAccuracy;
  late final Histogram _mlModelInferenceDuration;
  late final Counter _mlModelInvocations;

  void _registerMetrics() {
    // Standard App Metrics
    _loginCounter = Counter(
      name: 'app_login_total',
      help: 'Total number of login attempts.',
      labelNames: ['status'],
    );

    _uploadCounter = Counter(
      name: 'document_upload_total',
      help: 'Total number of document uploads.',
      labelNames: ['type'],
    );

    _apiDuration = Histogram(
      name: 'api_request_duration_seconds',
      help: 'API request duration in seconds.',
      labelNames: ['endpoint', 'method'],
      buckets: [0.1, 0.25, 0.5, 1, 2, 5, 10],
    );

    _errorCounter = Counter(
      name: 'app_errors_total',
      help: 'Total number of application errors.',
      labelNames: ['type', 'action'],
    );

    _activeSessions = Gauge(
      name: 'app_active_sessions',
      help: 'Current active sessions on this client (0 or 1).',
    );

    // MLOps specific metrics
    _mlModelAccuracy = Gauge(
      name: 'ml_model_prediction_accuracy',
      help: 'Accuracy of the latest ML model prediction.',
      labelNames: ['model_name'],
    );

    _mlModelInferenceDuration = Histogram(
      name: 'ml_model_inference_duration_seconds',
      help: 'Duration of ML model inference in seconds.',
      labelNames: ['model_name'],
      buckets: [0.01, 0.05, 0.1, 0.5, 1, 2, 5],
    );

    _mlModelInvocations = Counter(
      name: 'ml_model_invocations_total',
      help: 'Total number of ML model invocations.',
      labelNames: ['model_name', 'status'],
    );

    _registry.register(_loginCounter);
    _registry.register(_uploadCounter);
    _registry.register(_apiDuration);
    _registry.register(_errorCounter);
    _registry.register(_activeSessions);
    
    _registry.register(_mlModelAccuracy);
    _registry.register(_mlModelInferenceDuration);
    _registry.register(_mlModelInvocations);
  }

  // --- App Metric Loggers ---
  void logLogin(String status) {
    _loginCounter.labels([status]).inc();
    if (status == 'success') _activeSessions.value = 1.0;
    _pushMetrics();
  }

  void setSessionActive(bool active) {
    _activeSessions.value = active ? 1.0 : 0.0;
    _pushMetrics();
  }

  void logUpload(String type) {
    _uploadCounter.labels([type]).inc();
    _pushMetrics();
  }

  void recordApiDuration(String endpoint, String method, double seconds) {
    _apiDuration.labels([endpoint, method]).observe(seconds);
    _pushMetrics();
  }

  void logError(String type, String action) {
    _errorCounter.labels([type, action]).inc();
    _pushMetrics();
  }

  // --- MLOps Metric Loggers ---
  void logMlInference(String modelName, double seconds, double? accuracy, {bool successSize = true}) {
    _mlModelInvocations.labels([modelName, successSize ? 'success' : 'failure']).inc();
    _mlModelInferenceDuration.labels([modelName]).observe(seconds);
    if (accuracy != null) {
      _mlModelAccuracy.labels([modelName]).value = accuracy;
    }
    _pushMetrics();
  }

  Timer? _pushTimer;

  void _pushMetrics() {
    _pushTimer?.cancel();
    _pushTimer = Timer(const Duration(seconds: 1), () {
      _performPush();
    });
  }

  Future<void> _performPush() async {
    try {
      final buffer = StringBuffer();
      final metrics = await _registry.collectMetricFamilySamples();
      format.write004(buffer, metrics);
      
      final url = Uri.parse('${EnvConfig.prometheusPushgatewayUrl}/metrics/job/admin_app_flutter');
      
      final response = await http.post(
        url,
        body: buffer.toString(),
        headers: {'Content-Type': 'text/plain; version=0.0.4'},
      );
      
      if (response.statusCode < 200 || response.statusCode >= 300) {
        print('Error pushing metrics: ${response.statusCode}');
      }
    } catch (e) {
      print('Error pushing metrics: $e');
    }
  }
}
