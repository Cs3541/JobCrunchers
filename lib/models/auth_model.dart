import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cryptography/cryptography.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthError implements Exception {
  const AuthError(this.message);

  final String message;
}

class LoginChallenge {
  const LoginChallenge._(
    this._name,
    this._answers, {
    this.email,
    this.password,
    this.firebaseSignedIn = false,
  });

  final String _name;
  final String _answers;
  final String? email;
  final String? password;
  final bool firebaseSignedIn;

  bool get requiresAnswers => _answers.isNotEmpty;
}

class AuthModel {
  const AuthModel({
    this.read = _read,
    this.write = _write,
    this.hash = _hash,
    this.firebaseAuth,
    this.firestore,
  });

  static const _key = 'jobcrunchers.local.accounts.v1';

  static const questions = [
    'What was the name of your first school?',
    'What was your childhood nickname?',
  ];

  final Future<String?> Function() read;
  final Future<void> Function(String) write;
  final Future<String> Function(String, String) hash;
  final FirebaseAuth? firebaseAuth;
  final FirebaseFirestore? firestore;

  String? get currentUserId => firebaseAuth?.currentUser?.uid;
  bool get canChangePassword =>
      firebaseAuth == null || firebaseAuth?.currentUser?.email != null;

  Future<void> signInAsGuest() async {
    if (firebaseAuth == null) return;
    try {
      await firebaseAuth!.signInAnonymously();
    } on FirebaseAuthException catch (error) {
      throw _firebaseError(error);
    }
  }

  Future<void> signOut() async {
    await firebaseAuth?.signOut();
  }

  AuthError _firebaseError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return const AuthError('Enter a valid email address.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return const AuthError('Incorrect email or password.');
      case 'email-already-in-use':
        return const AuthError('That email is already registered.');
      case 'weak-password':
        return const AuthError('Use at least 8 characters for your password.');
      case 'operation-not-allowed':
        return const AuthError(
          'Email and password sign-in is not enabled in Firebase.',
        );
      case 'network-request-failed':
        return const AuthError('Could not connect to Firebase. Try again.');
      default:
        return AuthError(error.message ?? 'Firebase sign-in failed.');
    }
  }

  static Future<String?> _read() => SharedPreferencesAsync().getString(_key);

  static Future<void> _write(String data) =>
      SharedPreferencesAsync().setString(_key, data);

  // Hash passwords and security answers.
  static Future<String> _hash(String value, String salt) async {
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

    final salt = base64Encode(List.generate(16, (_) => random.nextInt(256)));

    return '$salt.${await hash(value, salt)}';
  }

  Future<bool> _matches(String value, String saved) async {
    final parts = saved.split('.');

    final actual = await hash(value, parts.first);
    final expected = parts.last;

    if (actual.length != expected.length) {
      return false;
    }

    var diff = 0;

    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }

    return diff == 0;
  }

  String _normalize(String value) {
    return value.trim().toLowerCase();
  }

  // Check both security answers.
  String _answers(List<String> entries) {
    final answers = entries
        .map((s) => _normalize(s).replaceAll(RegExp(r'\s+'), ' '))
        .toList();

    if (answers.length != questions.length || answers.contains('')) {
      throw const AuthError('Answer both security questions.');
    }

    return jsonEncode(answers);
  }

  // Load saved accounts.
  Future<List<Map<String, dynamic>>> _load() async {
    return (jsonDecode(await read() ?? '[]') as List)
        .cast<Map<String, dynamic>>();
  }

  // Find an account by username or email.
  Map<String, dynamic>? _find(List<Map<String, dynamic>> users, String id) {
    return users.where((user) {
      return user['username'] == id || user['email'] == id;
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

    if (!RegExp(r'^[a-z0-9][a-z0-9._-]{2,19}$').hasMatch(name)) {
      throw const AuthError(
        'Use 3–20 letters, numbers, periods, underscores '
        'or hyphens. Start with a letter or number.',
      );
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      throw const AuthError('Enter a valid email address.');
    }

    if (password.trim().length < 8) {
      throw const AuthError('Use at least 8 characters for your password.');
    }

    final secret = _answers(answers);

    final hashes = await Future.wait([_encode(password), _encode(secret)]);

    final users = await _load();

    if (_find(users, name) != null || _find(users, address) != null) {
      throw const AuthError('That email or username is already registered.');
    }

    if (firebaseAuth != null) {
      try {
        final credential = await firebaseAuth!.createUserWithEmailAndPassword(
          email: address,
          password: password,
        );
        await credential.user?.updateDisplayName(name);
        final uid = credential.user?.uid;
        if (uid != null && firestore != null) {
          await firestore!.collection('users').doc(uid).set({
            'email': address,
            'username': name,
            'securityAnswers': hashes.last,
          });
        }
      } on FirebaseAuthException catch (error) {
        throw _firebaseError(error);
      }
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
  Future<LoginChallenge> login(String identifier, String password) async {
    if (identifier.trim().isEmpty || password.isEmpty) {
      throw const AuthError('Enter your email or username and password.');
    }

    final normalizedId = _normalize(identifier);
    final user = _find(await _load(), normalizedId);

    if (user != null) {
      if (!await _matches(password, user['password'])) {
        throw const AuthError('Incorrect email, username or password.');
      }

      return LoginChallenge._(
        user['username'] as String,
        user['answers'] as String,
        email: user['email'] as String,
        password: password,
      );
    }

    final auth = firebaseAuth;
    if (auth == null || !normalizedId.contains('@')) {
      throw const AuthError(
        'Use your email address to sign in on a new device.',
      );
    }

    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: normalizedId,
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthError('Firebase did not return a signed-in user.');
      }

      final userDoc = await firestore
          ?.collection('users')
          .doc(firebaseUser.uid)
          .get();
      final data = userDoc?.data();
      final name =
          data?['username'] as String? ??
          firebaseUser.displayName ??
          normalizedId;
      return LoginChallenge._(
        name,
        data?['securityAnswers'] as String? ?? '',
        email: normalizedId,
        password: password,
        firebaseSignedIn: true,
      );
    } on FirebaseAuthException catch (error) {
      throw _firebaseError(error);
    }
  }

  Future<String> finishLogin(LoginChallenge challenge) async {
    if (!challenge.firebaseSignedIn && firebaseAuth != null) {
      final email = challenge.email;
      final password = challenge.password;
      if (email == null || password == null) {
        throw const AuthError('Could not migrate this local account.');
      }
      await _signInOrMigrate(
        email: email,
        password: password,
        username: challenge._name,
        securityAnswers: challenge._answers,
      );
    }

    return challenge._name;
  }

  // Verify both security questions.
  Future<String> verify(LoginChallenge challenge, List<String> answers) async {
    if (challenge.requiresAnswers &&
        !await _matches(_answers(answers), challenge._answers)) {
      if (challenge.firebaseSignedIn) {
        await firebaseAuth?.signOut();
      }
      throw const AuthError('Check both answers and try again.');
    }

    if (!challenge.firebaseSignedIn && firebaseAuth != null) {
      final email = challenge.email;
      final password = challenge.password;
      if (email == null || password == null) {
        throw const AuthError('Could not migrate this local account.');
      }
      await _signInOrMigrate(
        email: email,
        password: password,
        username: challenge._name,
        securityAnswers: challenge._answers,
      );
    }

    return challenge._name;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (currentPassword.isEmpty) {
      throw const AuthError('Enter your current password.');
    }
    if (newPassword.trim().length < 8) {
      throw const AuthError('Use at least 8 characters for your new password.');
    }

    final auth = firebaseAuth;
    final user = auth?.currentUser;
    final email = user?.email;
    if (auth == null || user == null || email == null) {
      throw const AuthError('Firebase password changes are not configured.');
    }

    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: currentPassword),
      );
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (error) {
      throw _firebaseError(error);
    }

    final users = await _load();
    final localUser = _find(users, email);
    if (localUser != null) {
      localUser['password'] = await _encode(newPassword);
      await write(jsonEncode(users));
    }
  }

  Future<void> requestPasswordReset({
    required String identifier,
    required List<String> answers,
  }) async {
    final normalizedId = _normalize(identifier);
    if (normalizedId.isEmpty) {
      throw const AuthError('Enter your email or username.');
    }

    final normalizedAnswers = _answers(answers);
    final users = await _load();
    final localUser = _find(users, normalizedId);
    String? email = localUser?['email'] as String?;
    String? savedAnswers = localUser?['answers'] as String?;

    if (email == null && normalizedId.contains('@')) {
      email = normalizedId;
    }

    final auth = firebaseAuth;
    final store = firestore;
    if (email != null && store != null) {
      final query = await store
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();
      if (query.docs.isNotEmpty) {
        savedAnswers = query.docs.single.data()['securityAnswers'] as String?;
      }
    }

    if (email == null || savedAnswers == null) {
      throw const AuthError('No account was found for that email or username.');
    }
    if (!await _matches(normalizedAnswers, savedAnswers)) {
      throw const AuthError('Check both security answers and try again.');
    }
    if (auth == null) {
      throw const AuthError('Password reset by email is not configured.');
    }

    try {
      await auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      throw _firebaseError(error);
    }
  }

  Future<void> _signInOrMigrate({
    required String email,
    required String password,
    required String username,
    required String securityAnswers,
  }) async {
    final auth = firebaseAuth!;
    UserCredential credential;
    try {
      credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      if (error.code != 'email-already-in-use') {
        throw _firebaseError(error);
      }
      try {
        credential = await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (signInError) {
        throw _firebaseError(signInError);
      }
    }

    await credential.user?.updateDisplayName(username);
    final uid = credential.user?.uid;
    if (uid != null && firestore != null) {
      await firestore!.collection('users').doc(uid).set({
        'email': email,
        'username': username,
        'securityAnswers': securityAnswers,
      }, SetOptions(merge: true));
    }
  }
}
