import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthError implements Exception {
  const AuthError(this.message);

  final String message;
}

class LoginChallenge {
  const LoginChallenge._(this._name, this._answers);

  final String _name;
  final String _answers;
}

class AuthModel {
  const AuthModel({
    this.read = _read,
    this.write = _write,
    this.hash = _hash,
  });

  static const _key = 'jobcrunchers.local.accounts.v1';

  static const questions = [
    'What was the name of your first school?',
    'What was your childhood nickname?',
  ];

  final Future<String?> Function() read;
  final Future<void> Function(String) write;
  final Future<String> Function(String, String) hash;

  static Future<String?> _read() =>
      SharedPreferencesAsync().getString(_key);

  static Future<void> _write(String data) =>
      SharedPreferencesAsync().setString(_key, data);

  // Hash passwords and security answers.
  static Future<String> _hash(
    String value,
    String salt,
  ) async {
    final kdf = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 600000,
      bits: 256,
    );

    final key = await kdf.deriveKeyFromPassword(
      password: value,
      nonce: base64Decode(salt),
    );

    return base64Encode(await key.extractBytes());
  }

  Future<String> _encode(String value) async {
    final random = Random.secure();

    final salt = base64Encode(
      List.generate(16, (_) => random.nextInt(256)),
    );

    return '$salt.${await hash(value, salt)}';
  }

  Future<bool> _matches(
    String value,
    String saved,
  ) async {
    final parts = saved.split('.');

    final actual = await hash(value, parts.first);
    final expected = parts.last;

    if (actual.length != expected.length) {
      return false;
    }

    var diff = 0;

    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^
          expected.codeUnitAt(i);
    }

    return diff == 0;
  }

  String _normalize(String value) {
    return value.trim().toLowerCase();
  }

  // Check both security answers.
  String _answers(List<String> entries) {
    final answers = entries
        .map(
          (s) => _normalize(s).replaceAll(
            RegExp(r'\s+'),
            ' ',
          ),
        )
        .toList();

    if (answers.length != questions.length ||
        answers.contains('')) {
      throw const AuthError(
        'Answer both security questions.',
      );
    }

    return jsonEncode(answers);
  }

  // Load saved accounts.
  Future<List<Map<String, dynamic>>> _load() async {
    return (jsonDecode(await read() ?? '[]') as List)
        .cast<Map<String, dynamic>>();
  }

  // Find an account by username or email.
  Map<String, dynamic>? _find(
    List<Map<String, dynamic>> users,
    String id,
  ) {
    return users.where((user) {
      return user['username'] == id ||
          user['email'] == id;
    }).firstOrNull;
  }

  // Create a new account.
  Future<String> signUp({
    required String username,
    required String email,
    required String password,
    required List<String> answers,
  }) async {
    final name = _normalize(username);
    final address = _normalize(email);

    if (!RegExp(r'^[a-z0-9][a-z0-9._-]{2,19}$')
        .hasMatch(name)) {
      throw const AuthError(
        'Use 3–20 letters, numbers, periods, underscores '
        'or hyphens. Start with a letter or number.',
      );
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(address)) {
      throw const AuthError(
        'Enter a valid email address.',
      );
    }

    if (password.trim().length < 8) {
      throw const AuthError(
        'Use at least 8 characters for your password.',
      );
    }

    final secret = _answers(answers);

    final hashes = await Future.wait([
      _encode(password),
      _encode(secret),
    ]);

    final users = await _load();

    if (_find(users, name) != null ||
        _find(users, address) != null) {
      throw const AuthError(
        'That email or username is already registered.',
      );
    }

    users.add({
      'username': name,
      'email': address,
      'password': hashes.first,
      'answers': hashes.last,
    });

    await write(jsonEncode(users));

    return name;
  }

  // Verify username and password.
  Future<LoginChallenge> login(
    String identifier,
    String password,
  ) async {
    if (identifier.trim().isEmpty || password.isEmpty) {
      throw const AuthError(
        'Enter your email or username and password.',
      );
    }

    final user = _find(
      await _load(),
      _normalize(identifier),
    );

    if (user == null ||
        !await _matches(password, user['password'])) {
      throw const AuthError(
        'Incorrect email, username or password.',
      );
    }

    return LoginChallenge._(
      user['username'],
      user['answers'],
    );
  }

  // Verify both security questions.
  Future<String> verify(
    LoginChallenge challenge,
    List<String> answers,
  ) async {
    if (!await _matches(
      _answers(answers),
      challenge._answers,
    )) {
      throw const AuthError(
        'Check both answers and try again.',
      );
    }

    return challenge._name;
  }
}