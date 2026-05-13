import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:restaurante_app/core/constants/app_constants.dart';
import 'package:restaurante_app/core/helpers/login_username_index.dart';
import 'package:restaurante_app/data/models/user_model.dart';

class UserController {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController nombreController = TextEditingController();
  final TextEditingController apellidosController = TextEditingController();
  final TextEditingController telefonoController = TextEditingController();
  final TextEditingController direccionController = TextEditingController();

  final TextEditingController userNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isUpdating = false;

  String adminEmail = FirebaseAuth.instance.currentUser!.email!;
  String adminPassword = 'Admin123'; 

  void dispose() {
    nombreController.dispose();
    apellidosController.dispose();
    telefonoController.dispose();
    direccionController.dispose();

    userNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
  }

  bool areFieldsContactDataValid() {
    final nombre = nombreController.text.trim();
    final apellidos = apellidosController.text.trim();
    final telefono = telefonoController.text.trim();
    final direccion = direccionController.text.trim();
    return AppConstants.nameRegex.hasMatch(nombre) &&
        AppConstants.surnameRegex.hasMatch(apellidos) &&
        AppConstants.phoneRegex.hasMatch(telefono) &&
        AppConstants.addressRegex.hasMatch(direccion);
  }

  bool areFieldsAccesDataValid() {
    final userName = userNameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();
    return AppConstants.usernameRegex.hasMatch(userName) &&
        AppConstants.emailRegex.hasMatch(email) &&
        AppConstants.passwordRegex.hasMatch(password);
  }

  void clearContactData() {
    nombreController.clear();
    apellidosController.clear();
    telefonoController.clear();
    direccionController.clear();
  }

  void clearAccessData() {
    userNameController.clear();
    emailController.clear();
    passwordController.clear();
  }

  Future<String?> registrarUsuario(
    WidgetRef ref, {
    required String nombre,
    required String apellidos,
    required String telefono,
    required String direccion,
    required String username,
    required String email,
    required String password,
    required String rol,
  }) async {
    try {
      // Crear usuario en Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user!.uid;

      final usuario = UserModel(
        uid: uid,
        nombre: nombre,
        apellidos: apellidos,
        telefono: telefono,
        direccion: direccion,
        email: email,
        username: username,
        rol: rol,
      );

      final userRef = _firestore.collection('usuario').doc(uid);
      final indexRef = _firestore
          .collection(LoginUsernameIndex.collectionName)
          .doc(LoginUsernameIndex.normalize(username));

      final batch = _firestore.batch();
      batch.set(userRef, usuario.toMap());
      batch.set(indexRef, {'email': email});
      await batch.commit();

      // Restaurar la sesión admin
      await _auth.signOut();
      await _auth.signInWithEmailAndPassword(email: adminEmail, password: adminPassword);
    } catch (e) {
      return e.toString();
    }
    return null;
  }

  Future<String?> updateUserPersonalInfo(UserModel user) async {
    try {
      await _firestore.collection('usuario').doc(user.uid).update({
        'nombre': user.nombre,
        'apellidos': user.apellidos,
        'telefono': user.telefono,
        'direccion': user.direccion,
      });
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> updateUserAccessInfo({
    required String uid,
    required String email,
    required String username,
  }) async {
    try {
      final userRef = _firestore.collection('usuario').doc(uid);
      final snap = await userRef.get();
      final oldUsername = snap.data()?['username'] as String? ?? '';

      final oldKey = LoginUsernameIndex.normalize(oldUsername);
      final newKey = LoginUsernameIndex.normalize(username);
      final index = _firestore.collection(LoginUsernameIndex.collectionName);

      final batch = _firestore.batch();
      batch.update(userRef, {
        'email': email,
        'username': username,
      });
      if (oldKey.isNotEmpty && oldKey != newKey) {
        batch.delete(index.doc(oldKey));
      }
      batch.set(index.doc(newKey), {'email': email});
      await batch.commit();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Rellena [login_username] desde [usuario] (usuarios creados antes del índice
  /// o fuera de la app). Límite 500 operaciones por lote de Firestore.
  Future<String?> rebuildLoginUsernameIndex() async {
    try {
      final snap = await _firestore.collection('usuario').get();
      WriteBatch batch = _firestore.batch();
      var pending = 0;
      for (final doc in snap.docs) {
        final data = doc.data();
        final username = (data['username'] as String?)?.trim() ?? '';
        final email = (data['email'] as String?)?.trim() ?? '';
        if (username.isEmpty || email.isEmpty) continue;
        final key = LoginUsernameIndex.normalize(username);
        if (key.isEmpty) continue;
        batch.set(
          _firestore.collection(LoginUsernameIndex.collectionName).doc(key),
          {'email': email},
        );
        pending++;
        if (pending >= 500) {
          await batch.commit();
          batch = _firestore.batch();
          pending = 0;
        }
      }
      if (pending > 0) {
        await batch.commit();
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deleteUser(String uid) async {
    try {
      final db = FirebaseFirestore.instance;
      final userRef = db.collection('usuario').doc(uid);
      final snap = await userRef.get();
      final username = snap.data()?['username'] as String? ?? '';

      final batch = db.batch();
      if (username.trim().isNotEmpty) {
        batch.delete(
          db
              .collection(LoginUsernameIndex.collectionName)
              .doc(LoginUsernameIndex.normalize(username)),
        );
      }
      batch.delete(userRef);
      await batch.commit();
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}
