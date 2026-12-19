import 'package:flutter/material.dart';

Widget buildBadgeIconWidget(String badgeKey, {double size = 22}) {
  IconData iconData;
  Color iconColor;
  Color bgColor;

  switch (badgeKey) {
    case 'streak_3':
      iconData = Icons.bolt_rounded;
      iconColor = const Color(0xFFFFB300);
      bgColor = const Color(0xFFFFB300).withOpacity(0.18);
      break;
    case 'streak_7':
      iconData = Icons.emoji_events_rounded;
      iconColor = const Color(0xFFFFD700);
      bgColor = const Color(0xFFFFD700).withOpacity(0.18);
      break;
    case 'no_snooze':
      iconData = Icons.shield_rounded;
      iconColor = const Color(0xFF00E5FF);
      bgColor = const Color(0xFF00E5FF).withOpacity(0.18);
      break;
    case 'speed_demon':
      iconData = Icons.speed_rounded;
      iconColor = const Color(0xFF8B5CF6);
      bgColor = const Color(0xFF8B5CF6).withOpacity(0.18);
      break;
    case 'nightmare_slayer':
      iconData = Icons.local_fire_department_rounded;
      iconColor = const Color(0xFFFF5E8A);
      bgColor = const Color(0xFFFF5E8A).withOpacity(0.18);
      break;
    default:
      iconData = Icons.military_tech_rounded;
      iconColor = const Color(0xFF7B61FF);
      bgColor = const Color(0xFF7B61FF).withOpacity(0.18);
  }

  return Container(
    width: size * 1.8,
    height: size * 1.8,
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: iconColor.withOpacity(0.35), width: 1),
    ),
    child: Center(
      child: Icon(iconData, color: iconColor, size: size),
    ),
  );
}
