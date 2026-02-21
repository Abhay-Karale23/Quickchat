import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:get_it/get_it.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:quick_chat/core/common/custom_button.dart';
import 'package:quick_chat/core/common/custom_text_field.dart';
import 'package:quick_chat/core/utils/ui_utils.dart';
// import 'package:quick_chat/data/repositories/auth_repository.dart';
import 'package:quick_chat/data/services/service_locator.dart';
import 'package:quick_chat/logic/cubits/auth/auth_cubit.dart';
import 'package:quick_chat/logic/cubits/auth/auth_state.dart';
import 'package:quick_chat/presentation/home/home_screen.dart';
import 'package:quick_chat/router/app_router.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isPasswordVisible = false;

  final _nameFocus = FocusNode();
  final _usernameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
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
    _nameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _nameFocus.dispose();
    _usernameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your full name';
    }
    return null;
  }

  String? _validateUsername(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a username';
    }
    if (value.length < 4) {
      return 'Username must be at least 4 characters long';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your email';
    }
    // Simple email regex
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your phone number';
    }
    // Simple phone number regex (10 digits)
    final phoneRegex = RegExp(r'^\+?[\d\s-]{10,}$');
    if (!phoneRegex.hasMatch(value)) {
      return 'Please enter a valid 10-digit phone number';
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

  Future<void> handleSignUp() async {
    // Implement sign-up logic here
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      await getIt<AuthCubit>().signUp(
        fullName: _nameController.text.trim(),
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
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
                          "Create Account",
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),

                        SizedBox(height: 20),

                        Text(
                          "Please fill the data to continue",
                          style: Theme.of(
                            context,
                          ).textTheme.bodyLarge?.copyWith(color: Colors.grey),
                        ),

                        SizedBox(height: 30),

                        CustomTextField(
                          controller: _nameController,
                          focusNode: _nameFocus,
                          validator: _validateName,
                          hintText: "Full Name",
                          prefixIcon: Icon(Icons.person_outline),
                        ),

                        SizedBox(height: 20),

                        CustomTextField(
                          controller: _usernameController,
                          focusNode: _usernameFocus,
                          validator: _validateUsername,
                          hintText: "Username",
                          prefixIcon: Icon(Icons.account_circle_outlined),
                        ),

                        SizedBox(height: 20),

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
                          controller: _phoneController,
                          focusNode: _phoneFocus,
                          validator: _validatePhone,
                          hintText: "Phone Number",
                          keyboardType: TextInputType.phone,
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),

                        SizedBox(height: 20),

                        CustomTextField(
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          validator: _validatePassword,
                          hintText: "Password",
                          obscureText: !_isPasswordVisible,
                          prefixIcon: Icon(Icons.lock_outlined),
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

                        SizedBox(height: 30),

                        Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeInOut,
                            width: state.status == AuthStatus.loading
                                ? 120
                                : MediaQuery.of(context).size.width - 40,
                            height: 50,
                            child: CustomButton(
                              onPressed: state.status == AuthStatus.loading
                                  ? null
                                  : handleSignUp,
                              text: "Sign Up",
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
                                        "Sign Up",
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
                              text: "Already have an account?  ",
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 14,
                              ),
                              children: [
                                TextSpan(
                                  text: " Login",
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),

                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () {
                                      // Navigator.pop(context);
                                      getIt<AppRouter>().pop();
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
