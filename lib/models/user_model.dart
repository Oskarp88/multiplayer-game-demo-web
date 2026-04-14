import 'dart:convert';

class UserModel {
  final String id;
  final String uid;
  final String provider;
  final bool emailVerified;

  final String name;
  final String lastName;
  final String username;
  final String email;
  final String photo;

  final bool isAdmin;
  final bool isUser;

  final List<String> amigos;
  final List<String> solicitudes;
  final List<String> invitaciones;

  final bool isNewUser;
  final String country;

  final int totalWins;
  final int totalMatches;

  final bool deleted;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserModel({
    required this.id,
    required this.uid,
    required this.provider,
    required this.emailVerified,
    required this.name,
    required this.lastName,
    required this.username,
    required this.email,
    required this.photo,
    required this.isAdmin,
    required this.isUser,
    required this.amigos,
    required this.solicitudes,
    required this.invitaciones,
    required this.isNewUser,
    required this.country,
    required this.totalWins,
    required this.totalMatches,
    required this.deleted,
    this.createdAt,
    this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['_id'] ?? '').toString(),
      uid: (json['uid'] ?? '').toString(),
      provider: (json['provider'] ?? 'local').toString(),
      emailVerified: json['emailVerified'] ?? false,

      name: (json['name'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      photo: (json['photo'] ?? '').toString(),

      isAdmin: json['role']?['isAdmin'] ?? false,
      isUser: json['role']?['user'] ?? true,

      amigos: List<String>.from((json['amigos'] ?? []).map((e) => e.toString())),
      solicitudes: List<String>.from((json['solicitudes'] ?? []).map((e) => e.toString())),
      invitaciones: List<String>.from((json['invitaciones'] ?? []).map((e) => e.toString())),

      isNewUser: json['isNewUser'] ?? false,
      country: (json['country'] ?? '').toString(),

      totalWins: json['totalWins'] ?? 0,
      totalMatches: json['totalMatches'] ?? 0,

      deleted: json['deleted'] ?? false,

      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,

      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'uid': uid,
      'provider': provider,
      'emailVerified': emailVerified,
      'name': name,
      'lastName': lastName,
      'username': username,
      'email': email,
      'photo': photo,
      'role': {
        'isAdmin': isAdmin,
        'user': isUser,
      },
      'amigos': amigos,
      'solicitudes': solicitudes,
      'invitaciones': invitaciones,
      'isNewUser': isNewUser,
      'country': country,
      'totalWins': totalWins,
      'totalMatches': totalMatches,
      'deleted': deleted,
      'createdAt': createdAt?.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

    String toRawJson() => jsonEncode(toJson());

  factory UserModel.fromRawJson(String source) =>
      UserModel.fromJson(jsonDecode(source));
}