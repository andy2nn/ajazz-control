const rates = [125, 250, 500, 1000, 2000, 4000, 8000];
const buttons = ['Левая', 'Правая', 'Колесо', 'Назад', 'Вперёд', 'DPI'];
const actions = [
  'Левый клик',
  'Правый клик',
  'Средний клик',
  'Назад',
  'Вперёд',
  'Смена DPI',
  'Отключена',
];

class Profile {
  int dpi, rate;
  final List<String> mapping;
  Profile({this.dpi = 1600, this.rate = 1000, List<String>? keys})
    : mapping = keys ?? actions.take(6).toList();
  factory Profile.decode(Map<String, dynamic> data) {
    final p = Profile(
      dpi: data['dpi'],
      rate: data['rate'],
      keys: List<String>.from(data['keys']),
    );
    if (!rates.contains(p.rate) ||
        p.dpi < 50 ||
        p.dpi > 42000 ||
        p.dpi % 50 != 0 ||
        p.mapping.length != 6 ||
        !p.mapping.every(actions.contains)) {
      throw const FormatException('Некорректный профиль');
    }
    return p;
  }
  Map<String, dynamic> toJson() => {'dpi': dpi, 'rate': rate, 'keys': mapping};
}
