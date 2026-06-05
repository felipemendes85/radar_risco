/// Tipos de métrica do corpo capturados do wearable (Garmin) ou manualmente.
enum MetricType {
  sleep, // horas de sono
  restingHr, // FC de repouso (bpm)
  hrv, // variabilidade da FC (ms)
  steps, // passos
  stress, // índice de estresse (0-100)
  bodyBattery, // body battery Garmin (0-100)
  weight; // peso (kg)

  String get dbValue {
    switch (this) {
      case MetricType.sleep:
        return 'sleep';
      case MetricType.restingHr:
        return 'resting_hr';
      case MetricType.hrv:
        return 'hrv';
      case MetricType.steps:
        return 'steps';
      case MetricType.stress:
        return 'stress';
      case MetricType.bodyBattery:
        return 'body_battery';
      case MetricType.weight:
        return 'weight';
    }
  }

  String get label {
    switch (this) {
      case MetricType.sleep:
        return 'Sono (h)';
      case MetricType.restingHr:
        return 'FC repouso (bpm)';
      case MetricType.hrv:
        return 'HRV (ms)';
      case MetricType.steps:
        return 'Passos';
      case MetricType.stress:
        return 'Estresse';
      case MetricType.bodyBattery:
        return 'Body Battery';
      case MetricType.weight:
        return 'Peso (kg)';
    }
  }

  static MetricType fromDb(String v) =>
      MetricType.values.firstWhere((t) => t.dbValue == v,
          orElse: () => MetricType.steps);
}

class BodyMetric {
  final String id;
  final DateTime date;
  final MetricType type;
  final double value;
  final String source; // 'garmin' | 'manual'

  const BodyMetric({
    required this.id,
    required this.date,
    required this.type,
    required this.value,
    required this.source,
  });

  factory BodyMetric.fromJson(Map<String, dynamic> json) => BodyMetric(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        type: MetricType.fromDb(json['type'] as String),
        value: (json['value'] as num).toDouble(),
        source: (json['source'] as String?) ?? 'manual',
      );

  Map<String, dynamic> toInsert(String userId) => {
        'user_id': userId,
        'date': date.toIso8601String().substring(0, 10),
        'type': type.dbValue,
        'value': value,
        'source': source,
      };
}
