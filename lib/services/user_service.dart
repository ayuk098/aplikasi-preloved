import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';

class UserService {
  static final Box _userBox = Hive.box('users');

  //hash password menggunakan SHA256
  static String hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  static Future<Map<String, dynamic>> registerUser({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 700));

    List users = _userBox.get('user_list', defaultValue: []);
    final exists = users.any((u) => u['email'] == email);
    if (exists) {
      return {'status': 'error', 'message': 'Email ini sudah terdaftar'};
    }
    final hashedPassword = hashPassword(password);

    final newUser = {
      "id": "user_${DateTime.now().millisecondsSinceEpoch}",
      "name": name,
      "email": email,
      "phone": phone,
      "password": hashedPassword,
    };

    users.add(newUser);
    await _userBox.put('user_list', users);

    return {'status': 'success', 'message': 'Registrasi berhasil'};
  }

  static Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    await Future.delayed(const Duration(milliseconds: 700));

    List users = _userBox.get('user_list', defaultValue: []);
    final user = users.firstWhere(
      (u) => u['email'] == email,
      orElse: () => {},
    );

    if (user.isEmpty) {
      return {'status': 'error', 'message': 'Email tidak terdaftar'};
    }

    final hashedPassword = hashPassword(password);

    if (user['password'] != hashedPassword) {
      return {'status': 'error', 'message': 'Password salah'};
    }

    await _userBox.put('current_user', user);

    return {
      'status': 'success',
      'message': 'Login berhasil',
      'data': user,
    };
  }

  static Future<void> logout() async {
    await _userBox.delete('current_user');
  }

  static Map<String, dynamic>? getCurrentUser() {
    return _userBox.get('current_user');
  }
}
