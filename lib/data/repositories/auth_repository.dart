import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:viet_du_ky/models/user_model.dart';

class AuthRepository {
  AuthRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<UserModel?> getProfile(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return _fromFirestore(snapshot.id, snapshot.data()!);
  }

  Future<UserModel?> restoreSession() async {
    final uid = _auth.currentUser?.uid;
    return uid == null ? null : getProfile(uid);
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = credential.user?.uid;
    if (uid == null) {
      throw StateError('Firebase Auth không trả về tài khoản.');
    }
    final profile = await getProfile(uid);
    if (profile == null) {
      await _auth.signOut();
      throw StateError('Tài khoản thiếu hồ sơ Firestore.');
    }
    if (!profile.isActive) {
      await _auth.signOut();
      throw StateError('Tài khoản đang bị khóa.');
    }
    return profile;
  }

  Future<UserModel> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      if (error.code != 'email-already-in-use') rethrow;
      credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    }

    final uid = credential.user?.uid;
    if (uid == null) {
      throw StateError('Firebase Auth không trả về tài khoản.');
    }

    final existing = await getProfile(uid);
    if (existing != null) return existing;

    final now = FieldValue.serverTimestamp();
    final profile = UserModel(
      firebaseUid: uid,
      email: email,
      passwordHash: '',
      fullName: fullName,
      phone: phone,
      role: 'TRAVELER',
      status: 'ACTIVE',
      createdAt: '',
      updatedAt: '',
      userCode: '#VDK-${DateTime.now().millisecondsSinceEpoch % 10000}',
      title: 'Hội viên Lữ Hành',
      memberTier: 'ĐỒNG',
      rewardPoints: 0,
      walletBalance: 0,
      subRole: 'TRAVELER',
    );

    await _firestore.collection('users').doc(uid).set({
      ...profile.toFirestore(),
      'createdAt': now,
      'updatedAt': now,
    });
    await credential.user?.updateDisplayName(fullName);
    return (await getProfile(uid)) ?? profile;
  }

  Future<void> logout() => _auth.signOut();

  Future<void> updateProfile({
    required String uid,
    required String fullName,
    required String phone,
  }) async {
    await _firestore.collection('users').doc(uid).update({
      'fullName': fullName,
      'phone': phone,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  UserModel _fromFirestore(String uid, Map<String, dynamic> data) {
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    return UserModel(
      firebaseUid: uid,
      email: (data['email'] ?? '') as String,
      passwordHash: '',
      fullName: (data['fullName'] ?? '') as String,
      phone: data['phone'] as String?,
      avatarPath: data['avatarUrl'] as String?,
      role: (data['role'] ?? 'TRAVELER') as String,
      status: (data['status'] ?? 'ACTIVE') as String,
      createdAt:
          createdAt is Timestamp ? createdAt.toDate().toIso8601String() : '',
      updatedAt:
          updatedAt is Timestamp ? updatedAt.toDate().toIso8601String() : '',
      userCode: (data['userCode'] ?? '#VDK-001') as String,
      title: (data['title'] ?? 'Hội viên Lữ Hành') as String,
      memberTier: (data['memberTier'] ?? 'ĐỒNG') as String,
      rewardPoints: (data['rewardPoints'] as num?)?.toInt() ?? 0,
      walletBalance: (data['walletBalance'] as num?)?.toDouble() ?? 0,
      subRole: (data['subRole'] ?? 'TRAVELER') as String,
    );
  }
}
