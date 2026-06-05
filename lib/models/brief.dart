/// "Sunday 8am Brief" — resumo semanal gerado por IA no backend.
class Brief {
  final String id;
  final int week;
  final DateTime sundayDate;
  final String babyText; // "Baby this week"
  final String bodyText; // resumo do body data 7v7
  final String fullMd; // markdown completo
  final bool read;

  const Brief({
    required this.id,
    required this.week,
    required this.sundayDate,
    required this.babyText,
    required this.bodyText,
    required this.fullMd,
    required this.read,
  });

  factory Brief.fromJson(Map<String, dynamic> json) => Brief(
        id: json['id'] as String,
        week: (json['week'] as num).toInt(),
        sundayDate: DateTime.parse(json['sunday_date'] as String),
        babyText: (json['baby_text'] as String?) ?? '',
        bodyText: (json['body_text'] as String?) ?? '',
        fullMd: (json['full_md'] as String?) ?? '',
        read: (json['read'] as bool?) ?? false,
      );
}
