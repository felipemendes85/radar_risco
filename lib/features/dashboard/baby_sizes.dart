/// Comparação do tamanho do bebê por semana (referência estática, offline).
/// O texto narrativo "Baby this week" do brief é gerado por IA; aqui ficam só
/// os comparativos rápidos exibidos no dashboard.
class BabySize {
  final String fruit;
  final String emoji;
  final String approx; // tamanho/peso aproximado

  const BabySize(this.fruit, this.emoji, this.approx);
}

/// Mapa semana -> tamanho. Cobre da semana 4 à 40.
const Map<int, BabySize> babySizes = {
  4: BabySize('semente de papoula', '•', '~2 mm'),
  5: BabySize('semente de gergelim', '•', '~3 mm'),
  6: BabySize('lentilha', '🫘', '~5 mm'),
  7: BabySize('mirtilo', '🫐', '~1 cm'),
  8: BabySize('framboesa', '🍇', '~1,6 cm'),
  9: BabySize('azeitona', '🫒', '~2,3 cm'),
  10: BabySize('morango', '🍓', '~3,1 cm'),
  11: BabySize('limão', '🍋', '~4,1 cm'),
  12: BabySize('lima', '🍈', '~5,4 cm'),
  13: BabySize('vagem', '🫛', '~7,4 cm'),
  14: BabySize('pêssego', '🍑', '~8,7 cm'),
  15: BabySize('maçã', '🍎', '~10 cm'),
  16: BabySize('abacate', '🥑', '~11,6 cm'),
  17: BabySize('pera', '🍐', '~13 cm'),
  18: BabySize('pimentão', '🫑', '~14,2 cm'),
  19: BabySize('tomate', '🍅', '~15,3 cm'),
  20: BabySize('banana', '🍌', '~16,4 cm'),
  21: BabySize('cenoura', '🥕', '~26,7 cm'),
  22: BabySize('espiga de milho', '🌽', '~27,8 cm'),
  23: BabySize('manga', '🥭', '~28,9 cm'),
  24: BabySize('milho', '🌽', '~30 cm'),
  25: BabySize('nabo', '🥬', '~34,6 cm'),
  26: BabySize('alface', '🥬', '~35,6 cm'),
  27: BabySize('couve-flor', '🥦', '~36,6 cm'),
  28: BabySize('berinjela', '🍆', '~37,6 cm'),
  29: BabySize('abóbora menina', '🎃', '~38,6 cm'),
  30: BabySize('repolho', '🥬', '~39,9 cm'),
  31: BabySize('coco', '🥥', '~41,1 cm'),
  32: BabySize('aipo', '🥬', '~42,4 cm'),
  33: BabySize('abacaxi', '🍍', '~43,7 cm'),
  34: BabySize('melão cantalupo', '🍈', '~45 cm'),
  35: BabySize('melão', '🍈', '~46,2 cm'),
  36: BabySize('alface romana', '🥬', '~47,4 cm'),
  37: BabySize('acelga', '🥬', '~48,6 cm'),
  38: BabySize('alho-poró', '🥬', '~49,8 cm'),
  39: BabySize('melancia pequena', '🍉', '~50,7 cm'),
  40: BabySize('abóbora', '🎃', '~51,2 cm'),
};

BabySize babySizeForWeek(int week) {
  if (week < 4) return const BabySize('sementinha', '•', 'minúsculo');
  if (week > 40) return babySizes[40]!;
  return babySizes[week] ?? babySizes[40]!;
}
