/// Gravidez ativa. A DPP (data provável do parto) pode vir informada direto ou
/// ser derivada da DUM (data da última menstruação) na camada de cálculo.
class Pregnancy {
  final String id;
  final String babyName;
  final DateTime? dum;
  final DateTime? dpp;

  const Pregnancy({
    required this.id,
    required this.babyName,
    this.dum,
    this.dpp,
  });

  factory Pregnancy.fromJson(Map<String, dynamic> json) => Pregnancy(
        id: json['id'] as String,
        babyName: (json['baby_name'] as String?) ?? 'Cecília',
        dum: json['dum'] != null ? DateTime.parse(json['dum'] as String) : null,
        dpp: json['dpp'] != null ? DateTime.parse(json['dpp'] as String) : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'baby_name': babyName,
        'dum': dum?.toIso8601String(),
        'dpp': dpp?.toIso8601String(),
      };
}
