import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:quick_chat/data/models/user_model.dart';
import 'package:quick_chat/data/services/base_repository.dart';

class ContactRepository extends BaseRepository {
  String get currentUserId => FirebaseAuth.instance.currentUser?.uid ?? '';

  Future<bool> requestContactPermission() async {
    return await FlutterContacts.requestPermission();
  }

  Future<List<Map<String, dynamic>>> getRegisteredContacts() async {
    try {
      //get device contacts with phone numbers
      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: true,
      );

      //extract phone numbers and normalize them like +917896541230 to 7896541230
      final phoneNumbers = contacts
          .where((contact) => contact.phones.isNotEmpty)
          .map(
            (contact) => {
              'name': contact.displayName,
              'phoneNumber': contact.phones.first.number
                  .replaceAll(RegExp(r'[^\d+]'), ''),
              'photo': contact.photo,
            }
          )
          .toList();

      //get all users from firestore
      final usersSnapshot = await firestore.collection("users").get();

      final registeredUsers = usersSnapshot.docs
          .map((doc) => UserModel.fromFireStore(doc))
          .toList();

      final matchedContacts = <Map<String, dynamic>>[];

      for (var contact in phoneNumbers) {
        String contactPhone = contact['phoneNumber'] as String;
        // Remove all non-digits for comparison (removes +)
        String cleanContactPhone = contactPhone.replaceAll(RegExp(r'\D'), '');

        final registeredUser = registeredUsers.where((user) {
            if (user.uid == currentUserId) return false;
            
            String userPhone = user.phoneNumber;
            String cleanUserPhone = userPhone.replaceAll(RegExp(r'\D'), '');

            // Check if numbers match directly or if one ends with the other (to handle country codes)
            // Checking last 10 digits is a safe bet for most regions
            if (cleanUserPhone == cleanContactPhone) return true;
            if (cleanUserPhone.length >= 10 && cleanContactPhone.length >= 10) {
              return cleanUserPhone.endsWith(cleanContactPhone.substring(cleanContactPhone.length - 10)) ||
                     cleanContactPhone.endsWith(cleanUserPhone.substring(cleanUserPhone.length - 10));
            }
            return false;
          }).firstOrNull;

        if (registeredUser != null) {
          matchedContacts.add({
            'id': registeredUser.uid,
            'name': contact['name'],
            'phoneNumber': registeredUser.phoneNumber,
          });
        }
      }

      return matchedContacts;
    } catch (e) {
      print('Error getting registered contacts: $e')  ;
      return [];
    }
  }
}
