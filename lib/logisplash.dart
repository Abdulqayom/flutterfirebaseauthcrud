import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart' as g;

class GoogleOnlyLoginScreen extends StatefulWidget {
  const GoogleOnlyLoginScreen({super.key});
  @override
  State<GoogleOnlyLoginScreen> createState() => _GoogleOnlyLoginScreenState();
}

class _GoogleOnlyLoginScreenState extends State<GoogleOnlyLoginScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _signInWithGoogle() async {
    setState(() { _busy = true; _error = null; });

    try {
      if (kIsWeb) {
        // Web: Firebase popup (no google_sign_in)
        await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      } else {
        // Android/iOS: google_sign_in plugin -> credential -> Firebase
        final g.GoogleSignIn googleSignIn = g.GoogleSignIn(scopes: const ['email']);
        final g.GoogleSignInAccount? account = await googleSignIn.signIn();
        if (account == null) { setState(() => _busy = false); return; } // cancelled

        final g.GoogleSignInAuthentication auth = await account.authentication;
        final credential = GoogleAuthProvider.credential(
          idToken: auth.idToken,
          accessToken: auth.accessToken,
        );
        await FirebaseAuth.instance.signInWithCredential(credential);
      }
      // Success: authStateChanges in main.dart takes user to Home
    } catch (e) {
      setState(() { _error = '$e'; _busy = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const FlutterLogo(size: 72),
              const SizedBox(height: 16),
              const Text('Sign in with Google to continue', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _signInWithGoogle,
                  icon: _busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.g_mobiledata),
                  label: Text(_busy ? 'Signing in…' : 'Continue with Google'),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
