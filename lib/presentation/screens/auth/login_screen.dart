import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:quick_chat/core/common/custom_button.dart';
import 'package:quick_chat/core/common/custom_text_field.dart';
import 'package:quick_chat/core/utils/ui_utils.dart';
import 'package:quick_chat/data/services/service_locator.dart';
import 'package:quick_chat/logic/cubits/auth/auth_cubit.dart';
import 'package:quick_chat/logic/cubits/auth/auth_state.dart';
import 'package:quick_chat/presentation/home/home_screen.dart';
import 'package:quick_chat/presentation/screens/auth/signup_screen.dart';
import 'package:quick_chat/router/app_router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isPasswordVisible = false;

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
          CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
        );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your email';
    }
    // Simple email regex
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters long';
    }
    return null;
  }

  Future<void> handleSignIn() async {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      await getIt<AuthCubit>().signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } else {
      // Form is not valid
      print("Form is not valid");
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      bloc: getIt<AuthCubit>(),
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          // Navigate to home screen
          getIt<AppRouter>().pushAndRemoveUntil(HomeScreen());
        } else if (state.status == AuthStatus.error && state.error != null) {
          UiUtils.showSnackBar(context, message: state.error!, isError: true);
        }
      },
      builder: (context, state) {
        return Scaffold(
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 60),

                        Text(
                          "Welcome Back",
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),

                        SizedBox(height: 15),

                        Text(
                          "Sign in to continue",
                          style: Theme.of(
                            context,
                          ).textTheme.bodyLarge?.copyWith(color: Colors.grey),
                        ),

                        SizedBox(height: 50),

                        CustomTextField(
                          controller: _emailController,
                          focusNode: _emailFocus,
                          validator: _validateEmail,
                          hintText: "Email",
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: Icon(Icons.email_outlined),
                        ),

                        SizedBox(height: 20),

                        CustomTextField(
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          validator: _validatePassword,
                          hintText: "Password",
                          obscureText: !_isPasswordVisible,
                          prefixIcon: Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _isPasswordVisible = !_isPasswordVisible;
                              });
                            },
                            icon: Icon(
                              _isPasswordVisible
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),

                        // Row(
                        //   mainAxisAlignment: MainAxisAlignment.end,
                        //   children: [
                        //     TextButton(
                        //       onPressed: () {},
                        //       child: Text(
                        //         "Forgot Password?",
                        //         style: Theme.of(context).textTheme.bodyMedium
                        //             ?.copyWith(
                        //               color: Theme.of(context).primaryColor,
                        //             ),
                        //       ),
                        //     ),
                        //   ],
                        // ),
                        SizedBox(height: 40),

                        Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeInOut,
                            width: state.status == AuthStatus.loading
                                ? 120
                                : MediaQuery.of(context).size.width - 40,
                            height: 50,
                            child: CustomButton(
                              onPressed: state.status == AuthStatus.loading ? null : handleSignIn,
                              text: "Login",
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 500),
                                child: state.status == AuthStatus.loading
                                    ? SpinKitThreeBounce(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                        size: 25,
                                      )
                                    : Text(
                                        "Login",
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onPrimary,
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: 20),

                        Center(
                          child: RichText(
                            text: TextSpan(
                              text: "Don't have an account?  ",
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 14,
                              ),
                              children: [
                                TextSpan(
                                  text: " Sign Up",
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),

                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () {
                                      // Navigate to signup screen
                                      // Navigator.push(
                                      //   context,
                                      //   MaterialPageRoute(
                                      //     builder: (context) => const SignupScreen(),
                                      //   ),
                                      // );
                                      getIt<AppRouter>().push(
                                        const SignupScreen(),
                                      );
                                    },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
