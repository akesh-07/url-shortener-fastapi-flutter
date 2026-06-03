import 'package:firebase_auth/firebase_auth.dart';

String firebaseAuthErrorMessage(FirebaseAuthException exception) {
  switch (exception.code) {
    case 'invalid-email':
      return 'Please enter a valid email address.';
    case 'email-already-in-use':
      return 'That email is already registered.';
    case 'weak-password':
      return 'Password should be at least 6 characters.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Incorrect email or password.';
    default:
      return 'Authentication failed. Please try again.';
  }
}
