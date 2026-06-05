/// Consulta/exame/vacina. As perguntas pendentes alimentam o one-pager.
class Appointment {
  final String id;
  final DateTime when;
  final String type; // consulta | exame | vacina
  final String? doctor;
  final String? location;
  final String? notes;
  final List<String> questions;

  const Appointment({
    required this.id,
    required this.when,
    required this.type,
    this.doctor,
    this.location,
    this.notes,
    this.questions = const [],
  });

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: json['id'] as String,
        when: DateTime.parse(json['when'] as String),
        type: (json['type'] as String?) ?? 'consulta',
        doctor: json['doctor'] as String?,
        location: json['location'] as String?,
        notes: json['notes'] as String?,
        questions: (json['questions'] as List?)?.cast<String>() ?? const [],
      );

  Map<String, dynamic> toInsert(String pregnancyId) => {
        'pregnancy_id': pregnancyId,
        'when': when.toIso8601String(),
        'type': type,
        'doctor': doctor,
        'location': location,
        'notes': notes,
        'questions': questions,
      };
}
