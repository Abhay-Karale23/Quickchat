import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quick_chat/data/models/chat_message.dart';

class ChatRoomModel {
  final String id;
  final List<String> participants;
  final String? lastMessage;
  final String? lastMessageSenderId;
  final Timestamp? lastMessageTime;
  final Map<String, Timestamp>? lastReadTime;
  final Map<String, String>? participantsName;
  final bool isTyping;
  final String? typingUserId;
  final bool isCallActive;
  final MessageStatus lastMessageStatus;

  ChatRoomModel({
    required this.id,
    required this.participants,
    this.lastMessage,
    this.lastMessageSenderId,
    this.lastMessageTime,
    Map<String, Timestamp>? lastReadTime,
    Map<String, String>? participantsName,
    this.isTyping = false,
    this.typingUserId,
    this.isCallActive = false,
    this.lastMessageStatus = MessageStatus.send,
  }) : lastReadTime = lastReadTime ?? {},
       participantsName = participantsName ?? {};

  factory ChatRoomModel.fromFireStore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatRoomModel(
      id: doc.id,
      participants: List<String>.from(data['participants'] ?? []),
      lastMessage: data['lastMessage'] ?? '',
      lastMessageSenderId: data['lastMessageSenderId'] ?? '',
      lastMessageTime: data['lastMessageTime'] ?? Timestamp.now(),
      lastReadTime: Map<String, Timestamp>.from(data['lastReadTime'] ?? {}),
      participantsName: Map<String, String>.from(data['participantsName'] ?? {}),
      isTyping: data['isTyping'] ?? false,
      typingUserId: data['typingUserId'] ?? '',
      isCallActive: data['isCallActive'] ?? false,
      lastMessageStatus: MessageStatus.values.firstWhere(
        (e) => e.toString() == data['lastMessageStatus'],
        orElse: () => MessageStatus.send,
      ),
    );
  }

    Map<String, dynamic> toMap() {
    return {
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageSenderId': lastMessageSenderId,
      'lastMessageTime': lastMessageTime,
      'lastReadTime': lastReadTime,
      'participantsName': participantsName,
      'isTyping': isTyping,
      'typingUserId': typingUserId,
      'isCallActive': isCallActive,
      'lastMessageStatus': lastMessageStatus.toString(),
    };
  }
}
