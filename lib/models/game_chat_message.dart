class GameChatMessage {
  final String id;
  final String gameId;
  final String userId;
  final String username;
  final String content;
  final DateTime? createdAt;

  GameChatMessage({
    required this.id,
    required this.gameId,
    required this.userId,
    required this.username,
    required this.content,
    this.createdAt,
  });

  factory GameChatMessage.fromJson(Map<String, dynamic> json) {
    return GameChatMessage(
      id: (json['id'] ?? '').toString(),
      gameId: (json['gameId'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}