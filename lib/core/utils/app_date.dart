/// Italian date labels used by the savings screens: `27/11`, `27/11/2026`,
/// `27 novembre 2026`.
abstract final class AppDate {
  static const _months = [
    'gennaio',
    'febbraio',
    'marzo',
    'aprile',
    'maggio',
    'giugno',
    'luglio',
    'agosto',
    'settembre',
    'ottobre',
    'novembre',
    'dicembre',
  ];

  static String short(DateTime date) => '${_two(date.day)}/${_two(date.month)}';

  static String medium(DateTime date) => '${short(date)}/${date.year}';

  static String long(DateTime date) => '${date.day} ${_months[date.month - 1]} ${date.year}';

  static String _two(int value) => value.toString().padLeft(2, '0');
}
