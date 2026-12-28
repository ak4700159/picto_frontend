class ChatMsg {
  final int chattingId;
  final String accountName;
  final String content;
  final int sendDatetime;
  final int userId;

  ChatMsg({
    required this.chattingId,
    required this.content,
    required this.accountName,
    required this.sendDatetime,
    required this.userId,
  });

  factory ChatMsg.fromJson(Map<String, dynamic> json) {
    return ChatMsg(
      chattingId: json['chattingId'],
      userId: json['userId'],
      sendDatetime: json['sendDatetime'],
      accountName: json['accountName'],
      content: json['content'],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is ChatMsg && chattingId == other.chattingId);

  @override
  int get hashCode => chattingId.hashCode;
}
