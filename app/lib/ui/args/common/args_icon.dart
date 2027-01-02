import 'package:flutter/material.dart';

IconData? argsFieldIcon(String? name) {
  switch (name) {
    case 'align-left':
      return Icons.format_align_left_rounded;
    case 'calendar':
      return Icons.calendar_today_rounded;
    case 'calendar-clock':
      return Icons.event_available_rounded;
    case 'clock':
      return Icons.access_time_rounded;
    case 'decimal':
      return Icons.straighten_rounded;
    case 'file':
      return Icons.insert_drive_file_outlined;
    case 'fire':
      return Icons.local_fire_department_rounded;
    case 'folder':
      return Icons.folder_outlined;
    case 'hand-pointer':
      return Icons.touch_app_outlined;
    case 'list':
      return Icons.list_rounded;
    case 'list-check':
      return Icons.checklist_rounded;
    case 'lock':
      return Icons.lock_outline_rounded;
    case 'number':
      return Icons.numbers;
    case 'priority':
      return Icons.flag_outlined;
    case 'settings':
      return Icons.settings_outlined;
    case 'sliders':
      return Icons.tune_rounded;
    case 'tag':
      return Icons.sell_outlined;
    case 'text':
      return Icons.text_fields_rounded;
    case 'timer':
      return Icons.timer_outlined;
    case 'toggle':
      return Icons.toggle_on_outlined;
    default:
      return null;
  }
}
