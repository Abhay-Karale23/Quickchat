import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:quick_chat/data/repositories/auth_repository.dart';
import 'package:quick_chat/data/repositories/chat_repository.dart';
import 'package:quick_chat/data/repositories/contact_repository.dart';
import 'package:quick_chat/firebase_options.dart';
import 'package:quick_chat/logic/cubits/auth/auth_cubit.dart';
import 'package:quick_chat/logic/cubits/chat/chat_cubit.dart';
import 'package:quick_chat/logic/cubits/theme/theme_cubit.dart';
import 'package:quick_chat/router/app_router.dart';

final getIt = GetIt.instance;

Future<void> setupServiceLocator() async {
  getIt.allowReassignment = true;
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  getIt.registerLazySingleton(() => AppRouter());
  getIt.registerLazySingleton<FirebaseFirestore>(
    () => FirebaseFirestore.instance,
  );
  getIt.registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance);
  getIt.registerLazySingleton(() => AuthRepository());
  getIt.registerLazySingleton(() => ContactRepository());
  getIt.registerLazySingleton(() => ChatRepository());
  getIt.registerLazySingleton(
    () => AuthCubit(authRepository: getIt<AuthRepository>()),
  );
  getIt.registerLazySingleton(() => ThemeCubit());
  getIt.registerFactory(
    () => ChatCubit(
      chatRepository: getIt<ChatRepository>(),
      currentUserId: getIt<FirebaseAuth>().currentUser!.uid,
    ),
  );
}
