import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class EventCategoryChips extends StatelessWidget {
  const EventCategoryChips({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  static const categories = <(String, IconData)>[
    ('Todo', Icons.auto_awesome),
    ('Música', Icons.music_note),
    ('Cine', Icons.movie_outlined),
    ('Deportes', Icons.sports_basketball_outlined),
  ];

  final String selected;
  final ValueChanged<String> onSelected;

  static bool matches(String selected, String eventCategory) {
    if (selected == 'Todo') return true;
    return _categoryKey(selected) == _categoryKey(eventCategory);
  }

  static String _categoryKey(String value) {
    final normalized = value
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u');
    return switch (normalized) {
      'musica' || 'music' || 'musical' => 'music',
      'cine' || 'movie' || 'movies' || 'film' || 'films' => 'film',
      'deporte' || 'deportes' || 'sport' || 'sports' => 'sport',
      _ => normalized,
    };
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final category in categories)
          Padding(
            padding: const EdgeInsets.only(right: 9),
            child: ChoiceChip(
              selected: selected == category.$1,
              showCheckmark: false,
              selectedColor: AppColors.accent,
              backgroundColor: AppColors.elevated,
              side: BorderSide(
                color: selected == category.$1
                    ? AppColors.accent
                    : AppColors.border,
              ),
              labelStyle: TextStyle(
                color: selected == category.$1
                    ? AppColors.background
                    : AppColors.text,
                fontWeight: selected == category.$1
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    category.$2,
                    size: 17,
                    color: selected == category.$1
                        ? AppColors.background
                        : AppColors.muted,
                  ),
                  const SizedBox(width: 6),
                  Text(category.$1),
                ],
              ),
              onSelected: (_) => onSelected(category.$1),
            ),
          ),
      ],
    ),
  );
}
