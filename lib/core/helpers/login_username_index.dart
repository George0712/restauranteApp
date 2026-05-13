import 'package:cloud_firestore/cloud_firestore.dart';

/// Índice público solo para login: documento por usuario normalizado → email.
/// La colección [collectionName] debe permitir `get` sin autenticación en reglas.
class LoginUsernameIndex {
  LoginUsernameIndex._();

  static const String collectionName = 'login_username';

  static String normalize(String username) => username.trim().toLowerCase();

  static Future<String?> resolveEmail(
    FirebaseFirestore firestore,
    String usernameOrEmail,
  ) async {
    final trimmed = usernameOrEmail.trim();
    if (trimmed.isEmpty) return null;
    final key = normalize(trimmed);
    if (key.isEmpty) return null;
    final doc =
        await firestore.collection(collectionName).doc(key).get();
    if (!doc.exists) return null;
    final email = doc.data()?['email'] as String?;
    if (email == null || email.trim().isEmpty) return null;
    return email.trim();
  }
}
