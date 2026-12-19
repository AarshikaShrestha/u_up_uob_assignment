class UserModel {
  final int id;
  final String name;
  final String email;
  final int streak;
  final int bestStreak;
  final int xp;
  final int level;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.streak = 0,
    this.bestStreak = 0,
    this.xp = 0,
    this.level = 1,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] is int
          ? json['id']
          : int.tryParse(json['id'].toString()) ?? 1,
      name: json['name'] ?? 'User',
      email: json['email'] ?? '',
      streak: json['streak'] ?? 0,
      bestStreak: json['best_streak'] ?? 0,
      xp: json['xp'] ?? 0,
      level: json['level'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'streak': streak,
      'best_streak': bestStreak,
      'xp': xp,
      'level': level,
    };
  }
}
