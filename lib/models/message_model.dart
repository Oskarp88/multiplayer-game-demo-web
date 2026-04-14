class MessageModel {
  final String from;
  final String to;
  final String content;
  final String id;
  final DateTime? createdAt;

  MessageModel({
    required this.from,
    required this.to,
    required this.content,
    required this.id,
    this.createdAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      from: (json['from'] ?? '').toString(),
      to: (json['to'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      id: (json['_id'] ?? '').toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}