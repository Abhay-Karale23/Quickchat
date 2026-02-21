// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
// import 'package:quick_chat/config/theme/app_theme.dart';
import 'package:quick_chat/data/repositories/auth_repository.dart';
import 'package:quick_chat/data/repositories/chat_repository.dart';
import 'package:quick_chat/data/repositories/contact_repository.dart';
import 'package:quick_chat/data/services/service_locator.dart';
// import 'package:quick_chat/logic/cubits/auth/auth_cubit.dart';
import 'package:quick_chat/logic/cubits/theme/theme_cubit.dart';
import 'package:quick_chat/presentation/chat/chat_message_screen.dart';
import 'package:quick_chat/presentation/screens/profile_screen.dart';
import 'package:quick_chat/presentation/widgets/chat_list_tile.dart';
import 'package:quick_chat/router/app_router.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ContactRepository _contactRepository;
  late final ChatRepository _chatRepository;

  @override
  void initState() {
    _contactRepository = getIt<ContactRepository>();
    _chatRepository = getIt<ChatRepository>();
    super.initState();
  }

  void _showContactList(BuildContext context) async {
    // Request permission first
    if (!await _contactRepository.requestContactPermission()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Contact permission denied")),
        );
      }
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                "Contacts",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _contactRepository.getRegisteredContacts(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(child: Text("Error: ${snapshot.error}"));
                    }
                    if (!snapshot.hasData) {
                      return Center(child: SpinKitThreeBounce(
                color: Theme.of(context).colorScheme.primary,
                size: 50.0,
              ),
            );
                    }
                    final contacts = snapshot.data!;
                    if (contacts.isEmpty) {
                      return const Center(child: Text("No Contacts Found"));
                    }
                    return ListView.builder(
                      itemCount: contacts.length,
                      itemBuilder: (context, index) {
                        final contact = contacts[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                            child: Text(contact['name'][0].toUpperCase(), style: TextStyle(color: Theme.of(context).colorScheme.onPrimaryContainer)),
                          ),
                          title: Text(contact['name']),
                          onTap: () {
                            getIt<AppRouter>().push(
                              ChatMessageScreen(
                                receiverId: contact['id'],
                                receiverName: contact['name'],
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = getIt<AuthRepository>().currentUser?.uid ?? "";

    return Scaffold(
      appBar: AppBar(
        elevation: 4,
        shadowColor: Theme.of(context).shadowColor,
        title: Text(
          "Chats",
          style: TextStyle(fontSize: 28),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        actions: [
          BlocBuilder<ThemeCubit, ThemeMode>(
            bloc: getIt<ThemeCubit>(),
            builder: (context, state) {
              return IconButton(
                onPressed: () {
                  getIt<ThemeCubit>().toggleTheme();
                },
                icon: Icon(
                  state == ThemeMode.light ? Icons.dark_mode : Icons.light_mode,
                  color: Theme.of(context).colorScheme.onPrimary,
                  size: 30,
                ),
              );
            },
          ),
          IconButton(
            onPressed: () {
              getIt<AppRouter>().push(const ProfileScreen());
            },
            icon: Icon(Icons.settings, color: Theme.of(context).colorScheme.onPrimary, size: 30),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: StreamBuilder(
        stream: _chatRepository.getChatRooms(currentUserId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            print(snapshot.error);
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData) {
            return Center(
              child: SpinKitThreeBounce(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
                size: 50.0,
              ),
            );
          }
          final chats = snapshot.data!;
          if (chats.isEmpty) {
            return const Center(
              child: Text("No chats available. Start a new chat!"),
            );
          }
          return ListView.builder(
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: Duration(milliseconds: 400 + (index * 100).clamp(0, 600)),
                curve: Curves.easeOut,
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 20 * (1 - value)),
                      child: child,
                    ),
                  );
                },
                child: ChatListTile(
                  chat: chat,
                  currentUserId: currentUserId,
                  onTap: () {
                    final otherUserId = chat.participants.firstWhere(
                        (id) => id != currentUserId);
                    final otherUsername =
                        chat.participantsName![otherUserId] ?? "Unknown";
                    getIt<AppRouter>().push(
                      ChatMessageScreen(
                        receiverId: otherUserId,
                        receiverName: otherUsername,
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () => _showContactList(context),
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Icon(Icons.chat, color: Theme.of(context).colorScheme.onPrimary, size: 30),
      ),
    );
  }
}
