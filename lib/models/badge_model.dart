class BadgeModel {
  final int? id;
  final String badgeKey;
  final String badgeName;
  final String description;
  final String icon;
  final String? unlockedAt;

  BadgeModel({
    this.id,
    required this.badgeKey,
    required this.badgeName,
    required this.description,
    required this.icon,
    this.unlockedAt,
  });

  factory BadgeModel.fromJson(Map<String, dynamic> json) {
    return BadgeModel(
      id: json['id'],
      badgeKey: json['badge_key'] ?? '',
      badgeName: json['badge_name'] ?? '',
      description: json['description'] ?? '',
      icon: json['icon'] ?? 'badge',
      unlockedAt: json['unlocked_at'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'badge_key': badgeKey,
    'badge_name': badgeName,
    'description': description,
    'icon': icon,
    'unlocked_at': unlockedAt,
  };
}
