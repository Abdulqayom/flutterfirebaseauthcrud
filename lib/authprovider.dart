// lib/core/providers/auth_provider.dart
import 'package:ffcrud/usermodel.dart';
import 'package:ffcrud/userservices.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final UserService _userService = UserService();

  User? _user;
  UserModel? _userModel;
  bool _isLoading = false;
  String? _error;

  // Getters for the UI
  User? get user => _user;
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;  // ✅ Now you can use auth.isLoading
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  AuthProvider() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  void _onAuthStateChanged(User? user) async {
    _user = user;
    if (user != null) {
      _userModel = await _userService.getUserById(user.uid);
      await _userService.updateUserOnlineStatus(user.uid, true);
    } else {
      _userModel = null;
    }
    notifyListeners();
  }

  Future<void> signInWithGoogle() async {
    try {
      _setLoading(true);
      _setError(null);

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        _setLoading(false); // user cancelled
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);

      if (userCredential.user != null) {
        final existingUser = await _userService.getUserById(
          userCredential.user!.uid,
        );

        if (existingUser == null) {
          final userModel = UserModel(
            uid: userCredential.user!.uid,
            email: userCredential.user!.email!,
            displayName: userCredential.user!.displayName ?? 'User',
            photoURL: userCredential.user!.photoURL,
            isOnline: true,
            lastSeen: DateTime.now(),
            createdAt: DateTime.now(),
          );

          await _userService.createUser(userModel);
        }
      }
    } catch (e) {
      _setError('Failed to sign in with Google: $e');
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    try {
      if (_user != null) {
        await _userService.updateUserOnlineStatus(_user!.uid, false);
      }
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      _setError('Failed to sign out: $e');
    }
  }

  Future<void> deleteAccount() async {
    try {
      _setLoading(true);
      if (_user != null) {
        await _userService.deleteUser(_user!.uid);
        await _user!.delete();
      }
    } catch (e) {
      _setError('Failed to delete account: $e');
    } finally {
      _setLoading(false);
    }
  }

  // 🔹 Private helpers
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? error) {
    _error = error;
    notifyListeners();
  }
}
