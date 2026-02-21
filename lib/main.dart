import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:async';
import 'package:quick_chat/config/theme/app_theme.dart';
import 'package:quick_chat/data/repositories/chat_repository.dart';
import 'package:quick_chat/data/services/service_locator.dart';
import 'package:quick_chat/logic/cubits/auth/auth_cubit.dart';
import 'package:quick_chat/logic/cubits/auth/auth_state.dart';
import 'package:quick_chat/logic/cubits/theme/theme_cubit.dart';
import 'package:quick_chat/logic/observer/app_life_cycle_observer.dart';
import 'package:quick_chat/presentation/home/home_screen.dart';
import 'package:quick_chat/presentation/screens/auth/login_screen.dart';
import 'package:quick_chat/presentation/screens/splash/splash_screen.dart';
import 'package:quick_chat/router/app_router.dart';

void main() async {
  await setupServiceLocator();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  AppLifeCycleObserver? _lifeCycleObserver;
  StreamSubscription? _authSubscription;
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _authSubscription = getIt<AuthCubit>().stream.listen((state) {
      if (state.status == AuthStatus.authenticated && state.user != null) {
        if (_lifeCycleObserver != null) {
          WidgetsBinding.instance.removeObserver(_lifeCycleObserver!);
        }
        _lifeCycleObserver = AppLifeCycleObserver(
          userId: state.user!.uid,
          chatRepository: getIt<ChatRepository>(),
        );
        WidgetsBinding.instance.addObserver(_lifeCycleObserver!);
      }
    });
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        setState(() {
          _showSplash = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    if (_lifeCycleObserver != null) {
      WidgetsBinding.instance.removeObserver(_lifeCycleObserver!);
    }
    super.dispose();
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      bloc: getIt<ThemeCubit>(),
      builder: (context, themeMode) {
        return GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            navigatorKey: getIt<AppRouter>().navigatorKey,
            title: 'Quick Chat App',
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            home: BlocBuilder<AuthCubit, AuthState>(
              bloc: getIt<AuthCubit>(),
              builder: (context, state) {
                if (_showSplash || state.status == AuthStatus.initial) {
                  return const SplashScreen();
                }
                if (state.status == AuthStatus.authenticated) {
                  return const HomeScreen();
                }
                return const LoginScreen();
              },
            ),
          ),
        );
      },
    );
  }
}

// base repository

// getit -- service locator -- like delivery boy
// It is a simple & powerful locator that helps to manage dependencies

// bloc and cubit
