import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

class AuthService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // WEB CLIENT ?? guruttopurno
    serverClientId: '538471729794-77a5gfdodg5hnuccrnm8h2h798ab9o82.apps.googleusercontent.com',
    scopes: [
      'email',
      'https://www.googleapis.com/auth/drive.file',
    ],
  );

  GoogleSignInAccount? _currentUser;
  GoogleSignInAccount? get currentUser => _currentUser;

  Future<GoogleSignInAccount?> trySilentSignIn() async {
    try {
      _currentUser = await _googleSignIn.signInSilently();
      return _currentUser;
    } catch (error) {
      print('Silent sign in error: $error');
      return null;
    }
  }

  Future<GoogleSignInAccount?> signIn() async {
    try {
      _currentUser = await _googleSignIn.signIn();
      return _currentUser;
    } catch (error) {
      print('Sign in error: $error');
      rethrow;
    }
  }

  Future<void> signOut() => _googleSignIn.disconnect();

  Future<Map<String, String>> getAuthHeaders() async {
    if (_currentUser == null) return {};
    return await _currentUser!.authHeaders;
  }
}
