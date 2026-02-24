import 'dart:math';
import 'package:adminapp/services/ml/ml_model_service.dart';
import 'package:adminapp/core/monitoring/metrics_service.dart';

/// A service to simulate Machine Learning model behavior.
/// 
/// Used for demonstrating MLOps monitoring capabilities.
class MockMLService {
  static final MockMLService _instance = MockMLService._internal();
  factory MockMLService() => _instance;
  MockMLService._internal();

  final Random _random = Random();

  /// Simulates a model prediction (e.g., Image Classification).
  Future<String> predictDocumentType(List<int> bytes) async {
    final startTime = DateTime.now();
    
    // Simulate network/processing latency (0.1s to 1.5s)
    final latencyMs = 100 + _random.nextInt(1400);
    await Future.delayed(Duration(milliseconds: latencyMs));
    
    // Simulate accuracy (0.85 to 0.99) - MODELS RETRAINED!
    final accuracy = 0.85 + (_random.nextDouble() * 0.14);
    
    // Random status
    final isSuccess = _random.nextDouble() > 0.05; // 5% failure rate

    final durationSeconds = DateTime.now().difference(startTime).inMilliseconds / 1000.0;
    
    // Log metrics to Prometheus
    MetricsService().logMlInference(
      'document_classifier_v1', 
      durationSeconds, 
      isSuccess ? accuracy : null,
      successSize: isSuccess,
    );

    // Update local UI state
    if (isSuccess) {
      MlModelService().updateRealtimeAccuracy(accuracy);
    }
    
    if (!isSuccess) throw Exception('Model inference failed');
    
    return 'Verified Format';
  }
}
