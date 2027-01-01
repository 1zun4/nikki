/// @agent claude-opus-5-6
enum ScheduleColor {
  red({'crimson', 'scarlet', 'coral', 'salmon'}),
  orange({'apricot', 'tangerine'}),
  yellow({'amber', 'gold', 'golden'}),
  green({'lime', 'emerald', 'mint', 'olive'}),
  teal({'turquoise', 'cyan', 'aqua'}),
  blue({'navy', 'sky', 'sky blue', 'azure', 'cobalt'}),
  purple({'violet', 'indigo', 'lavender', 'lilac'}),
  pink({'rose', 'magenta', 'fuchsia'});

  final Set<String> otherNames;

  const ScheduleColor(this.otherNames);

  static ScheduleColor? named(String? name) {
    final wanted = name?.trim().toLowerCase();
    for (final color in values) {
      if (color.name == wanted || color.otherNames.contains(wanted)) {
        return color;
      }
    }
    return null;
  }
}
