import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:quick_chat/data/models/chat_message.dart';
import 'package:quick_chat/data/models/chat_room_modal.dart';
import 'package:quick_chat/data/repositories/chat_repository.dart';
import 'package:quick_chat/data/services/service_locator.dart';

class ChatListTile extends StatelessWidget {
  final ChatRoomModel chat;
  final String currentUserId;
  final VoidCallback onTap;

  const ChatListTile({
    super.key,
    required this.chat,
    required this.currentUserId,
    required this.onTap,
  });

  String _getOtherUsername() {
    final otherUserId = chat.participants.firstWhere(
      (id) => id != currentUserId,
    );
    return chat.participantsName![otherUserId] ?? "Unknown";
  }

  String _formatLastMessageTime(Timestamp timestamp) {
    final messageDate = timestamp.toDate();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final messageDay = DateTime(
      messageDate.year,
      messageDate.month,
      messageDate.day,
    );

    if (messageDay == today) {
      return DateFormat.Hm().format(messageDate);
    } else if (messageDay == yesterday) {
      return 'Yesterday';
    } else {
      return DateFormat('dd/MM/yy').format(messageDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
        child: Text(
          _getOtherUsername()
              .split(' ')
              .map((name) => name[0].toUpperCase())
              .join(),
          style: const TextStyle(fontSize: 16),
        ),
      ),
      title: Text(
        _getOtherUsername(),
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Row(
        children: [
          if (chat.lastMessageSenderId == currentUserId) ...[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                Icons.done_all,
                key: ValueKey(chat.lastMessageStatus),
                size: 16,
                color: chat.lastMessageStatus == MessageStatus.read
                    ? (Theme.of(context).brightness == Brightness.dark
                        ? Colors.greenAccent
                        : Colors.green)
                    : (Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey.shade400
                        : Colors.grey),
              ),
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Text(
              (chat.lastMessage != null && chat.lastMessage!.isNotEmpty)
                  ? "${chat.lastMessageSenderId == currentUserId ? "You: " : ""}${chat.lastMessage}"
                  : "No messages yet",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (chat.lastMessageTime != null)
            Text(
              _formatLastMessageTime(chat.lastMessageTime!),
              style: Theme.of(context).textTheme.labelMedium,
            ),
          const SizedBox(height: 4),
          StreamBuilder<int>(
            stream: getIt<ChatRepository>().getUnreadMessagesCount(
              chat.id,
              currentUserId,
            ),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data == 0) {
                return const SizedBox.shrink();
              }
              return Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  snapshot.data.toString(),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}
