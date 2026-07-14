import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '579775767696-hvl5ereso3v8e8bjciil35r684fd5ec6.apps.googleusercontent.com',
  );

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null;

  AuthProvider() {
    _initAuth();
  }

  void _initAuth() {
    _supabase.auth.onAuthStateChange.listen((data) {
      final session = data.session;
      if (session != null) {
        _ensureUserProfile(session.user);
      } else {
        _currentUser = null;
        notifyListeners();
      }
    });

    final session = _supabase.auth.currentSession;
    if (session != null) {
      _ensureUserProfile(session.user);
    }
  }

  Future<void> _loadUserProfile(String userId) async {
    try {
      final response =
          await _supabase.from('profiles').select().eq('id', userId).single();

      _currentUser = UserModel.fromJson(response);
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading user profile: $e');
    }
  }

  Future<void> _ensureUserProfile(
    User user, {
    Map<String, dynamic>? profileData,
  }) async {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final email = user.email ?? (profileData?['email'] as String?) ?? '';

    String firstName = (profileData?['first_name'] as String?) ??
        (metadata['given_name'] as String?) ??
        (metadata['first_name'] as String?) ??
        '';
    String lastName = (profileData?['last_name'] as String?) ??
        (metadata['family_name'] as String?) ??
        (metadata['last_name'] as String?) ??
        '';

    if (firstName.isEmpty && lastName.isEmpty) {
      final fullName = (metadata['full_name'] as String?) ??
          (metadata['name'] as String?) ??
          (profileData?['full_name'] as String?) ??
          '';
      if (fullName.trim().isNotEmpty) {
        final parts = fullName.trim().split(RegExp(r'\s+'));
        firstName = parts.first;
        lastName = parts.length > 1 ? parts.skip(1).join(' ') : '';
      }
    }

    if (firstName.isEmpty) {
      firstName = email.contains('@') ? email.split('@').first : 'User';
    }

    final profile = <String, dynamic>{
      'id': user.id,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'phone_number': profileData?['phone_number'] as String?,
      'profile_picture': (metadata['avatar_url'] as String?) ??
          (metadata['picture'] as String?) ??
          (profileData?['profile_picture'] as String?),
    }..removeWhere((_, value) => value == null);

    try {
      await _supabase.from('profiles').upsert(
            profile,
            onConflict: 'id',
          );
    } catch (e) {
      debugPrint('Error syncing user profile: $e');
    }

    await _loadUserProfile(user.id);
  }

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        await _loadUserProfile(response.user!.id);
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _friendlyAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? phoneNumber,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'first_name': firstName,
          'last_name': lastName,
          'phone_number': phoneNumber,
          'full_name': '$firstName $lastName'.trim(),
        },
      );

      if (response.user != null) {
        await _ensureUserProfile(
          response.user!,
          profileData: {
            'email': email,
            'first_name': firstName,
            'last_name': lastName,
            'phone_number': phoneNumber,
          },
        );
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _friendlyAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      User? authenticatedUser;

      if (kIsWeb) {
        await _supabase.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: null,
          authScreenLaunchMode: LaunchMode.platformDefault,
        );
        authenticatedUser = _supabase.auth.currentUser;
      } else {
        authenticatedUser = await _signInWithNativeGoogle();
      }

      if (authenticatedUser != null) {
        await _ensureUserProfile(authenticatedUser);
        _isLoading = false;
        notifyListeners();
        return true;
      }

      throw const AuthException('Google sign-in did not return a user.');
    } on AuthException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } on PlatformException catch (e) {
      _error = _friendlyGooglePlatformError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _friendlyAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<User?> _signInWithNativeGoogle() async {
    final googleSignIn = GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: _googleServerClientId,
    );

    await googleSignIn.signOut();
    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      throw const AuthException('Google sign-in was cancelled.');
    }

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AuthException(
        'Google did not return an ID token. Check the Android OAuth client package name and SHA-1.',
      );
    }

    final response = await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: googleAuth.accessToken,
    );
    return response.user;
  }

  Future<void> signOut() async {
    if (!kIsWeb) {
      try {
        await GoogleSignIn(
          scopes: const ['email', 'profile'],
          serverClientId: _googleServerClientId,
        ).signOut();
      } catch (_) {
      }
    }
    await _supabase.auth.signOut();
    _currentUser = null;
    notifyListeners();
  }

  Future<bool> resetPassword(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _supabase.auth.resetPasswordForEmail(email);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = _friendlyAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  String _friendlyGooglePlatformError(PlatformException e) {
    if (e.code == 'sign_in_failed' && e.message?.contains('10') == true) {
      return 'Google sign-in is not fully configured. Confirm the Android OAuth package/SHA-1 and the Web OAuth client connected in Supabase.';
    }
    return e.message ?? e.toString();
  }

  String _friendlyAuthError(Object error) {
    final raw = error is AuthException ? error.message : error.toString();
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'The email or password entered is not correct. Please review it and try again.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Please confirm your email address before signing in.';
    }
    if (lower.contains('already registered') ||
        lower.contains('already exists')) {
      return 'An account already exists with these details. Please sign in instead.';
    }
    if (lower.contains('network') || lower.contains('socket')) {
      return 'Connection could not be completed. Please check your internet and try again.';
    }
    return raw.replaceFirst('Exception: ', '');
  }
}
