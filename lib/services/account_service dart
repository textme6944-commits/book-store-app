import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class UserProfile {
  final String name;
  final String email;
  final String avatarEmoji;
  final DateTime joinedAt;

  UserProfile({
    required this.name,
    required this.email,
    this.avatarEmoji = '📚',
    DateTime? joinedAt,
  }) : joinedAt = joinedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'avatarEmoji': avatarEmoji,
        'joinedAt': joinedAt.toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: json['name'] ?? '',
        email: json['email'] ?? '',
        avatarEmoji: json['avatarEmoji'] ?? '📚',
        joinedAt: DateTime.tryParse(json['joinedAt'] ?? '') ?? DateTime.now(),
      );
}

class AccountService {
  static const _keyProfile = 'user_profile';

  Future<UserProfile?> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyProfile);
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyProfile, jsonEncode(profile.toJson()));
  }

  Future<void> deleteProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyProfile);
  }

  Future<bool> isSignedIn() async {
    return (await getProfile()) != null;
  }
}
