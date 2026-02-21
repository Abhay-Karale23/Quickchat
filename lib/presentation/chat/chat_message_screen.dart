import 'dart:io';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';
import 'package:quick_chat/core/utils/ui_utils.dart';
import 'package:quick_chat/data/models/chat_message.dart';
import 'package:quick_chat/data/services/service_locator.dart';
import 'package:quick_chat/logic/cubits/chat/chat_cubit.dart';
import 'package:quick_chat/logic/cubits/chat/chat_state.dart';
import 'package:quick_chat/presentation/widgets/loading_dots.dart';

class ChatMessageScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;

  const ChatMessageScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
  });

  @override
  State<ChatMessageScreen> createState() => _ChatMessageScreenState();
}

class _ChatMessageScreenState extends State<ChatMessageScreen> {
  final TextEditingController _messageController = TextEditingController();
  late final ChatCubit _chatCubit;
  final _scollController = ScrollController();
  List<ChatMessage> _previousMessages = [];
  bool _isComposing = false;
  bool _showEmoji = false;
  bool _isSelectionMode = false;
  final Set<String> _selectedMessageIds = {};

  @override
  void initState() {
    _chatCubit = getIt<ChatCubit>();
    _chatCubit.enterChat(widget.receiverId);
    _messageController.addListener(_onTextChanged);
    _scollController.addListener(_onScroll);
    super.initState();
  }

  Future<void> _handleSendMessage() async {
    final messageText = _messageController.text.trim();
    if (messageText.isEmpty) {
      return;
    }
    _messageController.clear();

    await _chatCubit.sendMessage(
      content: messageText,
      receiverId: widget.receiverId,
    );
  }

  void _onScroll() {
    // load more messages when reaching to top
    if (_scollController.position.pixels >=
        _scollController.position.maxScrollExtent - 200) {
      _chatCubit.loadMoreMessages();
    }
  }

  void _onTextChanged() {
    final isComposing = _messageController.text.isNotEmpty;
    if (isComposing != _isComposing) {
      setState(() {
        _isComposing = isComposing;
      });
    }
    if (isComposing) {
      _chatCubit.startTyping();
    }
  }

  void _scrollToBottom() {
    if (_scollController.hasClients) {
      _scollController.animateTo(
        0,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _hasNewMessages(List<ChatMessage> messages) {
    if (messages.length != _previousMessages.length) {
      _previousMessages = messages;
      _scrollToBottom();
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scollController.dispose();
    _chatCubit.leaveChat();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 4,
        shadowColor: Theme.of(context).shadowColor,
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedMessageIds.clear();
                  });
                },
              )
            : null,
        title: _isSelectionMode
            ? Text(
                "${_selectedMessageIds.length} Selected",
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontSize: 18,
                ),
              )
            : Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.grey.withOpacity(0.1),
                    child: Text(
                      widget.receiverName[0].toUpperCase(),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  ),
                  SizedBox(width: 15),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.receiverName),
                      BlocBuilder<ChatCubit, ChatState>(
                        bloc: _chatCubit,
                        builder: (context, state) {
                          if (state.isReceiverTyping) {
                            return Row(
                              children: [
                                Container(
                                  margin: EdgeInsets.only(right: 4),
                                  child: LoadingDots(
                                    color:
                                        Theme.of(context).colorScheme.onPrimary,
                                  ),
                                ),
                                Text(
                                  "typing",
                                  style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.onPrimary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            );
                          }

                          if (state.isReceiverOnline) {
                            return Text(
                              "Online",
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onPrimary,
                                fontSize: 12,
                              ),
                            );
                          }
                          if (state.receiverLastSeen != null) {
                            final lastSeen = state.receiverLastSeen!.toDate();
                            return Text(
                              "Last seen at ${DateFormat('h:mm a').format(lastSeen)}",
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onPrimary,
                                fontSize: 12,
                              ),
                            );
                          }

                          return SizedBox.shrink();
                        },
                      ),
                    ],
                  ),
                ],
              ),

        actions: [
          if (_isSelectionMode)
            IconButton(
              icon: Icon(
                Icons.delete,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
              onPressed: () async {
                if (_selectedMessageIds.isNotEmpty) {
                  await _chatCubit.deleteMessages(_selectedMessageIds.toList());
                  setState(() {
                    _isSelectionMode = false;
                    _selectedMessageIds.clear();
                  });
                }
              },
            )
          else
          BlocBuilder<ChatCubit, ChatState>(
            bloc: _chatCubit,
            builder: (context, state) {
              if (state.isUserBlocked) {
                return TextButton.icon(
                  onPressed: () => _chatCubit.unBlockUser(widget.receiverId),
                  label: Text("Unblock", style: TextStyle(color: Theme.of(context).colorScheme.onPrimary)),
                  icon: Icon(Icons.block_outlined, color: Theme.of(context).colorScheme.onPrimary),
                );
              }
              return PopupMenuButton<String>(
                icon: Icon(Icons.more_vert),
                onSelected: (value) async {
                  if (value == "block") {
                  final bool? confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(
                        "Are you sure you want to block ${widget.receiverName} ?",
                        style: TextStyle(
                          fontSize: 18,
                          // fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: Text(
                            "Cancel",
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => {Navigator.pop(context, true)},
                          child: Text(
                            "Block",
                            style: TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) {
                    await _chatCubit.blockUser(widget.receiverId);
                  }
                  } else if (value == "delete_messages") {
                    setState(() {
                      _isSelectionMode = true;
                    });
                  }
                },
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: "block",
                    child: Text("Block User"),
                  ),
                  PopupMenuItem<String>(
                    value: "delete_messages",
                    child: Text("Delete Message"),
                  ),
                ],
              );
            },
          ),
        ],
      ),

      body: BlocConsumer<ChatCubit, ChatState>(
        listener: (context, state) {
          _hasNewMessages(state.messages);
          if (state.status == ChatStatus.error && state.error != null) {
            UiUtils.showSnackBar(context, message: state.error!, isError: true);
          }
        },
        bloc: _chatCubit,
        builder: (context, state) {
          if (state.status == ChatStatus.loading) {
            return Center(
              child: SpinKitThreeBounce(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
                size: 50.0,
              ),
            );
          }
          if (state.status == ChatStatus.error && state.messages.isEmpty) {
            return Center(child: Text(state.error ?? "Something went wrong!"));
          }
          return Column(
            children: [
              if (state.amIBlocked)
                Container(
                  padding: EdgeInsets.all(8),
                  color: Colors.red.withOpacity(0.1),
                  child: Text(
                    "You have been block by ${widget.receiverName}",
                    style: TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),

              Expanded(
                child: ListView.builder(
                  controller: _scollController,
                  reverse: true,
                  itemCount: state.messages.length,
                  itemBuilder: (context, index) {
                    final message = state.messages[index];
                    final isMe = message.senderId == _chatCubit.currentUserId;

                    bool showDateSeparator = false;
                    if (index == state.messages.length - 1) {
                      showDateSeparator = true;
                    } else {
                      final olderMessage = state.messages[index + 1];
                      final messageDate = message.timestamp.toDate();
                      final olderMessageDate = olderMessage.timestamp.toDate();
                      if (messageDate.day != olderMessageDate.day ||
                          messageDate.month != olderMessageDate.month ||
                          messageDate.year != olderMessageDate.year) {
                        showDateSeparator = true;
                      }
                    }

                    return Column(
                      children: [
                        if (showDateSeparator)
                          _DateSeparator(timestamp: message.timestamp),
                        GestureDetector(
                          onTap: _isSelectionMode
                              ? () {
                                  setState(() {
                                    if (_selectedMessageIds
                                        .contains(message.id)) {
                                      _selectedMessageIds.remove(message.id);
                                    } else {
                                      _selectedMessageIds.add(message.id);
                                    }
                                  });
                                }
                              : null,
                          child: Row(
                            children: [
                              if (_isSelectionMode)
                                Checkbox(
                                  value:
                                      _selectedMessageIds.contains(message.id),
                                  onChanged: (value) {
                                    setState(() {
                                      if (value == true) {
                                        _selectedMessageIds.add(message.id);
                                      } else {
                                        _selectedMessageIds.remove(message.id);
                                      }
                                    });
                                  },
                                ),
                              Expanded(
                                child: TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0.0, end: 1.0),
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeOutBack,
                                  builder: (context, value, child) {
                                    return Transform.scale(
                                      scale: value,
                                      alignment: isMe
                                          ? Alignment.centerRight
                                          : Alignment.centerLeft,
                                      child: child,
                                    );
                                  },
                                  child: MessageBubble(
                                      message: message, isMe: isMe),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              if (!state.amIBlocked && !state.isUserBlocked)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              setState(() {
                                _showEmoji = !_showEmoji;
                                if (_showEmoji) {
                                  FocusScope.of(context).unfocus();
                                }
                              });
                            },
                            icon: Icon(
                              Icons.emoji_emotions,
                              size: 30,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),

                          SizedBox(width: 10),

                          Expanded(
                            child: TextField(
                              onTap: () {
                                if (_showEmoji) {
                                  setState(() {
                                    _showEmoji = false;
                                  });
                                }
                              },
                              controller: _messageController,
                              keyboardType: TextInputType.multiline,
                              textCapitalization: TextCapitalization.sentences,
                              cursorColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                              decoration: InputDecoration(
                                hintText: "Type a message",
                                filled: true,
                                // ignore: deprecated_member_use
                                fillColor: Theme.of(
                                  context,
                                  // ignore: deprecated_member_use
                                ).colorScheme.surfaceContainerHighest,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 15,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(25),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _handleSendMessage,
                            icon: Icon(
                              Icons.send,
                              size: 30,
                              color: _isComposing
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.grey,
                            ),
                          ),
                        ],
                      ),

                      if (_showEmoji)
                        SizedBox(
                          height: 250,
                          child: EmojiPicker(
                            textEditingController: _messageController,
                            onEmojiSelected: (category, emoji) {
                              setState(() {
                                _isComposing =
                                    _messageController.text.isNotEmpty;
                              });
                            },
                            config: Config(
                              height: 250,
                              emojiViewConfig: EmojiViewConfig(
                                columns: 7,
                                emojiSizeMax:
                                    32.0 * (Platform.isAndroid ? 1.30 : 1.0),
                                verticalSpacing: 0,
                                horizontalSpacing: 0,
                                gridPadding: EdgeInsets.zero,
                                backgroundColor: Theme.of(
                                  context,
                                ).scaffoldBackgroundColor,
                                loadingIndicator: const SizedBox.shrink(),
                              ),
                              categoryViewConfig: CategoryViewConfig(
                                initCategory: Category.RECENT,
                                backgroundColor: Theme.of(
                                  context,
                                ).scaffoldBackgroundColor,
                                iconColor: Theme.of(
                                  context,
                                ).colorScheme.onSurface,
                                iconColorSelected: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                indicatorColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                dividerColor: Theme.of(
                                  context,
                                ).colorScheme.outline,
                              ),
                              bottomActionBarConfig: BottomActionBarConfig(
                                enabled: true,
                                backgroundColor: Theme.of(
                                  context,
                                ).scaffoldBackgroundColor,
                                buttonColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                                buttonIconColor: Theme.of(
                                  context,
                                ).colorScheme.onPrimary,
                              ),
                              skinToneConfig: SkinToneConfig(
                                enabled: true,
                                dialogBackgroundColor: Theme.of(
                                  context,
                                ).colorScheme.surface,
                                indicatorColor: Theme.of(
                                  context,
                                ).colorScheme.primary,
                              ),
                              searchViewConfig: SearchViewConfig(
                                backgroundColor: Theme.of(
                                  context,
                                ).scaffoldBackgroundColor,
                                buttonIconColor: Theme.of(
                                  context,
                                ).colorScheme.onSurface,
                                hintTextStyle: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DateSeparator extends StatelessWidget {
  final Timestamp timestamp;

  const _DateSeparator({required this.timestamp});

  String _formatDateSeparator(Timestamp timestamp) {
    final date = timestamp.toDate();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final dateToCompare = DateTime(date.year, date.month, date.day);

    if (dateToCompare == today) {
      return 'Today';
    } else if (dateToCompare == yesterday) {
      return 'Yesterday';
    } else {
      return DateFormat('MMMM d, y').format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10.0),
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Text(
          _formatDateSeparator(timestamp),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isMe;
  // final bool showTime;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMe,
    // this.showTime = true,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          left: isMe ? 64 : 8,
          right: isMe ? 8 : 64,
          top: 4,
          bottom: 4,
        ),
        padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: isMe
              ? Theme.of(context).colorScheme.primary
              // ignore: deprecated_member_use
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),

        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Text(
              message.content,
              style: TextStyle(
                fontSize: 16,
                color: isMe
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat.Hm().format(message.timestamp.toDate()),
                  style: TextStyle(
                    fontSize: 12,
                    color: isMe
                        ? Theme.of(
                            context,
                          ).colorScheme.onPrimary.withOpacity(0.7)
                        : Theme.of(
                            context,
                          ).colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),

                SizedBox(width: 5),

                if (isMe) ...[
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: Icon(
                      Icons.done_all,
                      key: ValueKey(message.status),
                      size: 16,
                      color: message.status == MessageStatus.read
                          ? (Theme.of(context).brightness == Brightness.dark
                              ? Colors.green.shade800
                              : Colors.greenAccent)
                          : Theme.of(context).colorScheme.onPrimary.withOpacity(0.7),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
