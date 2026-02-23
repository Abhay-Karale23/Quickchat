import 'dart:developer';
// import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:quick_chat/data/models/user_model.dart';
import 'package:quick_chat/data/services/base_repository.dart';

class AuthRepository extends BaseRepository {
  Stream<User?> get authStateChanges => auth.authStateChanges();

  Future<UserModel> signUp({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    UserCredential? userCredential;
    // Implement sign-up logic here
    try {
      final formattedPhoneNumber = phoneNumber.replaceAll(
        RegExp(r'[^\d+]'),
        "".trim(),
      );

      final phoneNumberExists = await checkPhoneNumberExists(
        formattedPhoneNumber,
      );
      if (phoneNumberExists) {
        throw "An account with this phone number already exists";
      }

      final usernameExists = await checkUsernameExists(username);
      if (usernameExists) {
        throw "An account with this username already exists";
      }

      userCredential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (userCredential.user == null) {
        throw "Failed to create user";
      }
      // create a user model amd save the user in the db firestore

      final user = UserModel(
        uid: userCredential.user!.uid,
        username: username,
        fullName: fullName,
        email: email,
        phoneNumber: formattedPhoneNumber,
      );
      await saveUserData(user);
      return user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw "An account with this email already exists";
      }
      rethrow;
    } catch (e) {
      // If sign up was successful but saving data failed, delete the user to allow re-signup
      if (userCredential?.user != null) {
        await userCredential!.user!.delete();
      }
      log(e.toString());
      rethrow;
    }
  }

  Future<bool> checkPhoneNumberExists(String phoneNumber) async {
    try {
      final formattedNumber = phoneNumber.replaceAll(RegExp(r'[^\d+]'), "".trim());
      final querySnapshot = await firestore
          .collection("users")
          .where("phoneNumber", isEqualTo: formattedNumber)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      log(e.toString());
      return false;
    }
  }

  Future<bool> checkUsernameExists(String username) async {
    try {
      final querySnapshot = await firestore
          .collection("users")
          .where("username", isEqualTo: username)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      log(e.toString());
      return false;
    }
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (userCredential.user == null) {
        throw "Failed to sign in user";
      }
      final userData = await getUserData(userCredential.user!.uid);
      return userData;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw "Invalid email";
      } else if (e.code == 'wrong-password') {
        throw "Password is incorrect";
      } else if (e.code == 'invalid-credential') {
        throw "Invalid email or password";
      }
      rethrow;
    } catch (e) {
      if (e == "User data not found") {
        throw "Invalid email";
      }
      log(e.toString());
      rethrow;
    }
  }

  Future<void> saveUserData(UserModel user) async {
    try {
      await firestore.collection("users").doc(user.uid).set(user.toMap());
    } catch (e) {
      throw "Failed to save user data";
    }
  }

  Future<void> signOut() async {
    await auth.signOut();
  }

  Future<UserModel> getUserData(String uid) async {
    try {
      final doc = await firestore.collection("users").doc(uid).get();
      if (!doc.exists) {
        throw "User data not found";
      }
      log(doc.id);
      return UserModel.fromFireStore(doc);
    } catch (e) {
      if (e == "User data not found") rethrow;
      throw "Failed to get user data";
    }
  }

  Future<void> updateUserData(UserModel user) async {
    try {
      await firestore.collection("users").doc(user.uid).update(user.toMap());
    } catch (e) {
      throw "Failed to update user data";
    }
  }
}
