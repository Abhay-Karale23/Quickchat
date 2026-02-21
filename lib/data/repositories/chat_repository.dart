import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:quick_chat/data/models/chat_message.dart';
import 'package:quick_chat/data/models/chat_room_modal.dart';
import 'package:quick_chat/data/models/user_model.dart';
import 'package:quick_chat/data/services/base_repository.dart';

class ChatRepository extends BaseRepository {
  CollectionReference get _chatRooms => firestore.collection('chatRooms');

  CollectionReference getChatRoomMessages(String chatRoomId) {
    return _chatRooms.doc(chatRoomId).collection('messages');
  }

  Future<ChatRoomModel> getOrCreateChatRoom(
    String currentUserId,
    String otherUserId,
  ) async {
    final users = [currentUserId, otherUserId]..sort();
    //how it will look like eg. abcd xyz => abcdxyz or xyz abcd => xyzabcd
    final roomId = users.join("_");

    final roomDoc = await _chatRooms.doc(roomId).get();

    if (roomDoc.exists) {
      return ChatRoomModel.fromFireStore(roomDoc);
    }

    final currentUserData =
        (await firestore.collection("users").doc(currentUserId).get()).data()
            as Map<String, dynamic>;
    final otherUserData =
        (await firestore.collection("users").doc(otherUserId).get()).data()
            as Map<String, dynamic>;
    final participantsName = {
      currentUserId: currentUserData['fullName']?.toString() ?? "",
      otherUserId: otherUserData['fullName']?.toString() ?? "",
    };

    final newRoom = ChatRoomModel(
      id: roomId,
      participants: users,
      participantsName: participantsName,
      lastReadTime: {
        currentUserId: Timestamp.now(),
        otherUserId: Timestamp.now(),
      },
    );

    await _chatRooms.doc(roomId).set(newRoom.toMap());
    return newRoom;
  }

  Future<void> sendMessage({
    required String chatRoomId,
    required String senderId,
    required String receiverId,
    required String content,
    MessageType type = MessageType.text,
  }) async {
    //batch write
    final batch = firestore.batch();

    //get message sub collection
    final messageRef = getChatRoomMessages(chatRoomId);
    final messageDoc = messageRef.doc();

    //chat message
    final message = ChatMessage(
      id: messageDoc.id,
      chatRoomId: chatRoomId,
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      type: type,
      timestamp: Timestamp.now(),
      status: MessageStatus.send,
      readBy: [senderId],
    );

    //add message to sub collection
    batch.set(messageDoc, message.toMap());

    //update chatroom
    batch.update(_chatRooms.doc(chatRoomId), {
      'lastMessage': content,
      'lastMessageSenderId': senderId,
      'lastMessageTime': message.timestamp,
      'lastMessageStatus': MessageStatus.send.toString(),
    });

    //commit batch
    await batch.commit();
  }

  Stream<List<ChatMessage>> getMessages(
    String chatRoomId, {
    DocumentSnapshot? lastDocument,
  }) {
    var query = getChatRoomMessages(
      chatRoomId,
    ).orderBy('timestamp', descending: true).limit(20);
    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }
    return query.snapshots().map(
      (snapshot) =>
          snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList(),
    );
  }

  Future<List<ChatMessage>> getMoreMessages(
    String chatRoomId, {
    required DocumentSnapshot lastDocument,
  }) async {
    final query = getChatRoomMessages(chatRoomId)
        .orderBy('timestamp', descending: true)
        .startAfterDocument(lastDocument)
        .limit(20);

    final snapshot = await query.get();
    return snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList();
  }

  Stream<List<ChatRoomModel>> getChatRooms(String userId) {
    // chatroom ---> participants ---> userid ---> lasttimemessage
    return _chatRooms
        .where("participants", arrayContains: userId)
        .orderBy("lastMessageTime", descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ChatRoomModel.fromFireStore(doc))
              .toList(),
        );
  }

  Stream<int> getUnreadMessagesCount(String chatRoomId, String userId) {
    return getChatRoomMessages(chatRoomId)
        .where("receiverId", isEqualTo: userId)
        .where("status", isEqualTo: MessageStatus.send.toString())
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markMessagesAsRead(String chatRoomId, String userId) async {
    try {
      //get all unread messages where user is receiver
      final unreadMessages = await getChatRoomMessages(chatRoomId)
          .where("receiverId", isEqualTo: userId)
          .where("status", isEqualTo: MessageStatus.send.toString())
          .get();


      WriteBatch batch = firestore.batch();
      int batchCount = 0;

      for (final doc in unreadMessages.docs) {
        batch.update(doc.reference, {
          "readBy": FieldValue.arrayUnion([userId]),
          "status": MessageStatus.read.toString(),
        });
        batchCount++;

        if (batchCount >= 500) {
          await batch.commit();
          batch = firestore.batch();
          batchCount = 0;
        }
      }

      if (batchCount > 0) {
        await batch.commit();

        // Update ChatRoom lastMessageStatus if the last message was from the other user
        final roomRef = _chatRooms.doc(chatRoomId);
        final roomSnapshot = await roomRef.get();
        if (roomSnapshot.exists) {
          final data = roomSnapshot.data() as Map<String, dynamic>;
          if (data['lastMessageSenderId'] != userId) {
            await roomRef
                .update({'lastMessageStatus': MessageStatus.read.toString()});
          }
        }
      }
    } catch (e) {
      rethrow;
    }
  }

  Stream<Map<String, dynamic>> getUserOnlineStatus(String userId) {
    return firestore.collection("users").doc(userId).snapshots().map((
      snapshot,
    ) {
      final data = snapshot.data();
      return {
        "isOnline": data?['isOnline'] ?? false,
        "lastSeen": data?['lastSeen'],
      };
    });
  }

  Future<void> updateOnlineStatus(String userId, bool isOnline) async {
    await firestore.collection("users").doc(userId).update({
      "isOnline": isOnline,
      "lastSeen": Timestamp.now(),
    });
  }

  Future<void> updateTypingStatus(
    String chatRoomId,
    bool isTyping,
    String userId,
  ) async {
    try {
      final doc = await _chatRooms.doc(chatRoomId).get();
      if (!doc.exists) {
        throw Exception("Chat room not found");
      }
      await _chatRooms.doc(chatRoomId).update({
        "isTyping": isTyping,
        "typingUserId": isTyping ? userId : null,
      });
    } catch (e) {
      // print("Error updating typing status");
    }
  }

  Stream<Map<String, dynamic>> getTypingStatus(String chatRoomId) {
    return _chatRooms.doc(chatRoomId).snapshots().map((snapshot) {
      if (!snapshot.exists) {
        return {"isTyping": false, "typingUserId": null};
      }
      final data = snapshot.data() as Map<String, dynamic>;
      return {
        "isTyping": data['isTyping'] ?? false,
        "typingUserId": data['typingUserId'],
      };
    });
  }

  Future<void> blockUser(String currentUserId, String blockedUserId) async {
    final userRef = firestore.collection("users").doc(currentUserId);
    await userRef.update({
      "blockedUsers": FieldValue.arrayUnion([blockedUserId]),
    });
  }

  Future<void> unBlockUser(String currentUserId, String blockedUserId) async {
    final userRef = firestore.collection("users").doc(currentUserId);
    await userRef.update({
      "blockedUsers": FieldValue.arrayRemove([blockedUserId]),
    });
  }

  Stream<bool> isUserBlocked(String currentUserId, String otherUserId) {
    return firestore
        .collection("users")
        .doc(currentUserId)
        .snapshots()
        .map((doc) {
          final userData = UserModel.fromFireStore(doc);
          return userData.blockedUsers.contains(otherUserId);
        });
  }

  Stream<bool> amIBlocked(String currentUserId, String otherUserId) {
    return firestore
        .collection("users")
        .doc(otherUserId)
        .snapshots()
        .map((doc) {
          final userData = UserModel.fromFireStore(doc);
          return userData.blockedUsers.contains(currentUserId);
        });
  }

  Future<void> updateParticipantName(String userId, String newName) async {
    try {
      final querySnapshot = await _chatRooms
          .where('participants', arrayContains: userId)
          .get();

      final batch = firestore.batch();

      for (final doc in querySnapshot.docs) {
        batch.update(doc.reference, {'participantsName.$userId': newName});
      }

      await batch.commit();
    } catch (e) {
      throw "Failed to update name in chat rooms";
    }
  }

  Future<void> deleteMessages(String chatRoomId, List<String> messageIds) async {
    try {
      final messagesRef = getChatRoomMessages(chatRoomId);

      // Fetch potential new last messages (current last + candidates)
      // We fetch a few more than the number of deleted messages to be safe
      final limit = messageIds.length + 10;
      final querySnapshot = await messagesRef
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      final docs = querySnapshot.docs;

      // Find the first document that is NOT in the list of messages to delete
      QueryDocumentSnapshot? newLastMessageDoc;
      for (var doc in docs) {
        if (!messageIds.contains(doc.id)) {
          newLastMessageDoc = doc;
          break;
        }
      }

      final batch = firestore.batch();

      for (final id in messageIds) {
        batch.delete(messagesRef.doc(id));
      }

      if (newLastMessageDoc != null) {
        final data = newLastMessageDoc.data() as Map<String, dynamic>;
        batch.update(_chatRooms.doc(chatRoomId), {
          'lastMessage': data['content'],
          'lastMessageSenderId': data['senderId'],
          'lastMessageTime': data['timestamp'],
          'lastMessageStatus': data['status'],
        });
      } else if (docs.length < limit) {
        // We fetched all messages and they are all being deleted
        batch.update(_chatRooms.doc(chatRoomId), {
          'lastMessage': '',
          'lastMessageSenderId': '',
          'lastMessageTime': null,
          'lastMessageStatus': MessageStatus.send.toString(),
        });
      }

      await batch.commit();

      // Handle the edge case where we had more messages than we fetched
      if (newLastMessageDoc == null && docs.length >= limit) {
        final postSnapshot = await messagesRef
            .orderBy('timestamp', descending: true)
            .limit(1)
            .get();

        if (postSnapshot.docs.isNotEmpty) {
          final lastMessageDoc = postSnapshot.docs.first;
          final data = lastMessageDoc.data() as Map<String, dynamic>;
          await _chatRooms.doc(chatRoomId).update({
            'lastMessage': data['content'],
            'lastMessageSenderId': data['senderId'],
            'lastMessageTime': data['timestamp'],
            'lastMessageStatus': data['status'],
          });
        } else {
          await _chatRooms.doc(chatRoomId).update({
            'lastMessage': '',
            'lastMessageSenderId': '',
            'lastMessageTime': null,
            'lastMessageStatus': MessageStatus.send.toString(),
          });
        }
      }
    } catch (e) {
      throw "Failed to delete messages";
    }
  }
}
