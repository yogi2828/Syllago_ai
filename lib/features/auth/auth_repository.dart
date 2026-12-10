import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(FirebaseAuth.instance, GoogleSignIn());
});

class AuthRepository {
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  AuthRepository(this._auth, this._googleSignIn);

  Stream<User?> get authStateChange => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<void> _syncUserProfile(User? user) async {
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        'lastLoginAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Non-blocking: do not fail sign-in if Firestore database or rules are not yet configured.
    }
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // If already signed in (e.g. with email), we link the account
      UserCredential result;
      if (_auth.currentUser != null) {
        final isLinked = _auth.currentUser!.providerData.any((userInfo) => userInfo.providerId == 'google.com');
        if (!isLinked) {
          result = await _auth.currentUser!.linkWithCredential(credential);
        } else {
          return null;
        }
      } else {
        result = await _auth.signInWithCredential(credential);
      }
      await _syncUserProfile(result.user);
      return result;
    } catch (e) {
      rethrow;
    }
  }

  Future<UserCredential> signInWithEmailAndPassword(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(email: email, password: password);
    await _syncUserProfile(result.user);
    return result;
  }

  Future<UserCredential> signUpWithEmailAndPassword(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    await _syncUserProfile(result.user);
    return result;
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }
  
  Future<void> linkEmailAndPassword(String email, String password) async {
    final credential = EmailAuthProvider.credential(email: email, password: password);
    if (_auth.currentUser != null) {
        await _auth.currentUser!.linkWithCredential(credential);
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
