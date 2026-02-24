import 'package:flutter/foundation.dart';

class ModelMetadata {
  final String name;
  final String version;
  final String framework;
  final double accuracy;
  final DateTime lastRetrained;

  ModelMetadata({
    required this.name,
    required this.version,
    required this.framework,
    required this.accuracy,
    required this.lastRetrained,
  });
}

class MlModelService {
  static final MlModelService _instance = MlModelService._internal();
  factory MlModelService() => _instance;
  MlModelService._internal();

  /// Reactive notifier for the latest prediction accuracy.
  final ValueNotifier<double> latestAccuracy = ValueNotifier<double>(0.942);

  void updateRealtimeAccuracy(double newAccuracy) {
    latestAccuracy.value = newAccuracy;
  }

  Future<ModelMetadata> getLatestModelInfo() async {
    return ModelMetadata(
      name: "Document Classifier",
      version: "1.0.5",
      framework: "TensorFlow Lite",
      accuracy: latestAccuracy.value,
      lastRetrained: DateTime.now(),
    );
  }
}
