import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Classifies whether a given spend is a healthy/productive habit, a habit the
/// user likely wants to reduce, or simply neutral. This is the backbone of the
/// "good vs bad spending" reports.
enum HabitType {
  good,
  neutral,
  bad;

  /// Stable value persisted in SQLite. Never change these strings.
  String get dbValue {
    switch (this) {
      case HabitType.good:
        return 'good';
      case HabitType.neutral:
        return 'neutral';
      case HabitType.bad:
        return 'bad';
    }
  }

  String get label {
    switch (this) {
      case HabitType.good:
        return 'Good habit';
      case HabitType.neutral:
        return 'Neutral';
      case HabitType.bad:
        return 'Bad habit';
    }
  }

  String get shortLabel {
    switch (this) {
      case HabitType.good:
        return 'Good';
      case HabitType.neutral:
        return 'Neutral';
      case HabitType.bad:
        return 'Bad';
    }
  }

  Color get color {
    switch (this) {
      case HabitType.good:
        return AppColors.success;
      case HabitType.neutral:
        return AppColors.textSecondary;
      case HabitType.bad:
        return AppColors.error;
    }
  }

  Color get lightColor => color.withValues(alpha: 0.12);

  IconData get icon {
    switch (this) {
      case HabitType.good:
        return Icons.sentiment_satisfied_alt_rounded;
      case HabitType.neutral:
        return Icons.sentiment_neutral_rounded;
      case HabitType.bad:
        return Icons.sentiment_dissatisfied_rounded;
    }
  }

  static HabitType fromString(String? value) {
    switch (value) {
      case 'good':
        return HabitType.good;
      case 'bad':
        return HabitType.bad;
      default:
        return HabitType.neutral;
    }
  }
}
