import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class AuthService {

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  final FirebaseFirestore
      _firestore =
          FirebaseFirestore.instance;

  // 🔐 SIGN UP
  Future<User?> signUp({
    required String email,
    required String password,
    required String name,
  }) async {

    try {

      final credential =
          await _auth
              .createUserWithEmailAndPassword(

        email: email,
        password: password,
      );

      final user =
          credential.user;

      if (user != null) {

        // ✅ Save real name in Firebase Auth
        await user.updateDisplayName(name);

        // ✅ Verification email
        await user.sendEmailVerification();

        // ✅ Firestore user document
        await _firestore
            .collection('agents')
            .doc(user.uid)
            .set({

          'uid': user.uid,

          'name': name,

          'email': email,

          'phone': '',

          'profileImage': '',

          'role': 'rider',


        });
      }

      return user;

    } on FirebaseAuthException catch (e) {
      print("--- FIREBASE SIGNUP ERROR ---");
      print("e.code: ${e.code}");
      print("e.message: ${e.message}");
      print("Full exception context: $e");
      print("-----------------------------");
      rethrow;
    } catch (e) {
      print("--- UNKNOWN SIGNUP ERROR ---");
      print(e);
      print("----------------------------");
      rethrow;
    }
  }

  // 🔐 LOGIN
Future<User?> login({
  required String email,
  required String password,
}) async {
  try {
    print("LOGIN ATTEMPT:");
    print("EMAIL: $email");

    final credential =
        await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    print("LOGIN SUCCESS UID: ${user?.uid}");
    print("EMAIL VERIFIED: ${user?.emailVerified}");

    return user;

  } on FirebaseAuthException catch (e) {

    print("FIREBASE LOGIN ERROR CODE: ${e.code}");
    print("FIREBASE LOGIN ERROR MESSAGE: ${e.message}");

    throw e.message ?? "Login failed";

  } catch (e) {

    print("UNKNOWN LOGIN ERROR: $e");

    throw e.toString();
  }
}

      

  // 🔐 GOOGLE SIGN IN
  Future<UserCredential?> signInWithGoogle() async {

    try {
      if (kIsWeb) {
        GoogleAuthProvider authProvider = GoogleAuthProvider();
        UserCredential userCredential =
            await FirebaseAuth.instance.signInWithPopup(authProvider);

        final user = userCredential.user;

        if (user != null) {
          await FirebaseFirestore.instance
              .collection('agents')
              .doc(user.uid)
              .set({
            'name': user.displayName ?? '',
            'email': user.email ?? '',
            'uid': user.uid,
            'phone': '',
            'profileImage': '',
            'role': 'rider',
          }, SetOptions(merge: true));
        }

        return userCredential;
      } else {
        final GoogleSignInAccount? googleUser =
            await GoogleSignIn().signIn();

        if (googleUser == null) {
          return null;
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        UserCredential userCredential =
            await FirebaseAuth.instance.signInWithCredential(credential);

        final user = userCredential.user;

        if (user != null) {
          await FirebaseFirestore.instance
              .collection('agents')
              .doc(user.uid)
              .set({
            'name': user.displayName ?? '',
            'email': user.email ?? '',
            'uid': user.uid,
            'phone': '',
            'profileImage': '',
            'role': 'rider',
          }, SetOptions(merge: true));
        }

        return userCredential;
      }

    } catch (e) {

      print(
        "Google Sign-In Error: $e",
      );

      return null;
    }
  }

  // 🚪 LOGOUT
  Future<void> logout() async {

    try {
      if (!kIsWeb) {
        await GoogleSignIn().signOut();
      }

      await _auth.signOut();

    } catch (e) {

      throw "Failed to log out";
    }
  }
}