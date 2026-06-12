class AppConstants {
  //user
  static final RegExp usernameRegex = RegExp(r'^.{3,20}$');
  /// Incluye caracteres habituales (p. ej. + en alias) para no tratar un correo
  /// válido como "nombre de usuario" y fallar en [login_username].
  static final RegExp emailRegex =
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp passwordRegex = RegExp(r'^(?=.*[A-Za-z])(?=.*\d)[A-Za-z\d@$!%*?&]{6,}$');

  static final RegExp nameRegex = RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿ0-9\s]{3,}$');
  static final RegExp surnameRegex = RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿ\s]{3,}$');
  static final RegExp phoneRegex = RegExp(r'^\+?[1-9]\d{9,14}$');
  /// Dirección flexible: letras, números y signos habituales (#, -, /, etc.), mín. 5 caracteres.
  static final RegExp addressRegex =
      RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿ0-9\s#.,/-]{5,}$');

  static final RegExp priceRegex = RegExp(r'^\d{1,7}(,\d{1,2})?$');
  static final RegExp timePreparationRegex = RegExp(r'^\d+$');
  static final RegExp ingredientesRegex = RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿ0-9\s,.-]{3,}$');

  static final RegExp descriptionCategoryRegex = RegExp(r'^[A-Za-zÀ-ÖØ-öø-ÿ\s]{3,100}$');
}
