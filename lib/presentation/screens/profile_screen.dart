import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:quick_chat/core/common/custom_button.dart';
import 'package:quick_chat/core/common/custom_text_field.dart';
import 'package:quick_chat/core/utils/ui_utils.dart';
import 'package:quick_chat/data/services/service_locator.dart';
import 'package:quick_chat/logic/cubits/auth/auth_cubit.dart';
import 'package:quick_chat/logic/cubits/auth/auth_state.dart';
import 'package:quick_chat/presentation/screens/auth/login_screen.dart';
import 'package:quick_chat/router/app_router.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _authCubit = getIt<AuthCubit>();

  @override
  void initState() {
    super.initState();
    final user = _authCubit.state.user;
    if (user != null) {
      _nameController.text = user.fullName;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _updateProfile() async {
    if (_nameController.text.isEmpty) return;
    FocusScope.of(context).unfocus();
    await _authCubit.updateProfile(fullName: _nameController.text.trim());
    if (mounted) {
      if (_authCubit.state.error == null) {
         UiUtils.showSnackBar(context, message: "Profile updated successfully");
      } else {
         UiUtils.showSnackBar(context, message: _authCubit.state.error ?? "Failed to update profile", isError: true);
      }
    }
  }

  void _handleLogout() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          "Are you sure you want to logout?",
          style: TextStyle(
            fontSize: 18,
            // fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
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
            child: const Text(
              "Logout",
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
      await getIt<AuthCubit>().signOut();
      getIt<AppRouter>().pushAndRemoveUntil(const LoginScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
      ),
      body: BlocBuilder<AuthCubit, AuthState>(
        bloc: _authCubit,
        builder: (context, state) {
          final user = state.user;
          if (user == null) return const Center(child: Text("User not found"));

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),
                CircleAvatar(
                  radius: 50,
                  backgroundColor: Theme.of(context).primaryColor,
                  child: Text(
                    user.fullName.isNotEmpty
                        ? user.fullName[0].toUpperCase()
                        : "?",
                    style: const TextStyle(fontSize: 40, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 40),
                CustomTextField(
                  controller: _nameController,
                  hintText: "Full Name",
                  prefixIcon: const Icon(Icons.person),
                ),
                const SizedBox(height: 20),
                _buildReadOnlyField(
                  "Email",
                  user.email,
                  Icons.email,
                ),
                const SizedBox(height: 20),
                _buildReadOnlyField(
                  "Username",
                  user.username,
                  Icons.alternate_email,
                ),
                const SizedBox(height: 20),
                _buildReadOnlyField(
                  "Phone",
                  user.phoneNumber,
                  Icons.phone,
                ),
                const SizedBox(height: 40),
                Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                    width: state.status == AuthStatus.loading
                        ? 120
                        : MediaQuery.of(context).size.width - 40,
                    height: 50,
                    child: CustomButton(
                      onPressed: state.status == AuthStatus.loading ? null : _updateProfile,
                      text: "Update Profile",
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 500),
                        child: state.status == AuthStatus.loading
                            ? SpinKitThreeBounce(
                                color: Theme.of(context).colorScheme.primary,
                                size: 25,
                              )
                            : Text("Update Profile", style: TextStyle(color: Theme.of(context).colorScheme.onPrimary)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                TextButton.icon(
                  onPressed: _handleLogout,
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text(
                    "Logout",
                    style: TextStyle(color: Colors.red, fontSize: 16),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
      title: Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      subtitle: Text(value, style: TextStyle(fontSize: 16, color: Theme.of(context).colorScheme.onSurface)),
      contentPadding: EdgeInsets.zero,
    );
  }
}
