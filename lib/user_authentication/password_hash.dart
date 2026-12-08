import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

// Salted, iterated SHA-256 so plaintext passwords are never stored.
const int _hashIterations = 20000;

String generatePasswordSalt() {
  final random = Random.secure();
  return base64UrlEncode(List<int>.generate(16, (_) => random.nextInt(256)));
}

String hashPassword(String password, String salt) {
  var digest = sha256.convert(utf8.encode('$salt:$password'));
  for (var i = 0; i < _hashIterations; i++) {
    digest = sha256.convert(utf8.encode('$salt:$digest'));
  }
  return digest.toString();
}

bool passwordMatches(Map<String, dynamic> user, String password) {
  final hash = user['passwordHash']?.toString();
  final salt = user['salt']?.toString();
  if (hash != null && salt != null) {
    return hashPassword(password, salt) == hash;
  }
  final legacyPassword = user['password']?.toString();
  return legacyPassword != null && legacyPassword == password;
}

Map<String, dynamic> secureUserData(Map<String, dynamic> user) {
  final secured = Map<String, dynamic>.from(user)..remove('password');
  if (secured['passwordHash'] != null && secured['salt'] != null) {
    return secured;
  }
  final legacyPassword = user['password']?.toString();
  if (legacyPassword == null) return secured;
  final salt = generatePasswordSalt();
  secured['salt'] = salt;
  secured['passwordHash'] = hashPassword(legacyPassword, salt);
  return secured;
}

String generateAuthToken() {
  final random = Random.secure();
  return base64UrlEncode(List<int>.generate(32, (_) => random.nextInt(256)));
}
