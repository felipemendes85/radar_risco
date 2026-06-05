/// Resumo de 1 página gerado por IA para levar na consulta.
class OnePager {
  final String id;
  final String? appointmentId;
  final String contentMd;
  final DateTime generatedAt;

  const OnePager({
    required this.id,
    required this.appointmentId,
    required this.contentMd,
    required this.generatedAt,
  });

  factory OnePager.fromJson(Map<String, dynamic> json) => OnePager(
        id: json['id'] as String,
        appointmentId: json['appointment_id'] as String?,
        contentMd: (json['content_md'] as String?) ?? '',
        generatedAt: DateTime.parse(json['generated_at'] as String),
      );
}
