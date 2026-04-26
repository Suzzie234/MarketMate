import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role; // 'farmer' or 'buyer'
  final String? phone;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
  });

  factory UserModel.fromMap(Map<String, dynamic> d, String uid) {
    return UserModel(
      uid: uid,
      name: d['name'] ?? '',
      email: d['email'] ?? '',
      role: d['role'] ?? 'farmer',
      phone: d['phone'],
    );
  }
}

class AuthProvider extends ChangeNotifier {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  UserModel? _currentUser;
  bool _isLoading = false;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentUser != null;

  AuthProvider() {
    // Listen to Firebase auth state changes
    _auth.authStateChanges().listen((user) async {
      if (user != null) {
        await _fetchUserData(user.uid);
      } else {
        _currentUser = null;
        notifyListeners();
      }
    });
  }

  Future<void> _fetchUserData(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        _currentUser = UserModel.fromMap(
            doc.data() as Map<String, dynamic>, uid);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error fetching user data: $e');
    }
  }

  Future<String?> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password.trim());
      await _fetchUserData(cred.user!.uid);
      return null; // null = success
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign in failed';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
    String? phone,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password.trim());

      final userData = {
        'name': name.trim(),
        'email': email.trim(),
        'role': role,
        'phone': phone,
        'createdAt': DateTime.now().toIso8601String(),
      };

      await _db.collection('users').doc(cred.user!.uid).set(userData);

      _currentUser = UserModel.fromMap(userData, cred.user!.uid);
      return null; // null = success
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign up failed';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    _currentUser = null;
    notifyListeners();
  }
}