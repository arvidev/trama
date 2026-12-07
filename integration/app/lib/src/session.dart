import 'package:material_ui/material_ui.dart';

/// The signed-in user of the app. The token never reaches a screen: the
/// `AuthHeader` service middleware adds it to the requests.
final class Session extends ChangeNotifier {
  String? _token;
  Map<String, Object?>? _user;

  /// The bearer token, or `null` when signed out.
  String? get token => _token;

  /// The user as `POST /auth/login` gave it.
  Map<String, Object?>? get user => _user;

  /// Whether someone is signed in.
  bool get signedIn => _token != null;

  /// Keeps the session of [user].
  void signIn(String token, Map<String, Object?> user) {
    _token = token;
    _user = Map.unmodifiable(user);
    notifyListeners();
  }

  /// Forgets the session.
  void signOut() {
    _token = null;
    _user = null;
    notifyListeners();
  }
}
