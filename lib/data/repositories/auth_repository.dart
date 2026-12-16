import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:viet_du_ky/models/user_model.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthRepository {
  AuthRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  static Future<void>? _googleInit;
  static const String _googleServerClientId =
      '887763100575-tmqceo6ua0v63b058a6dqnl37s6bjfgs.apps.googleusercontent.com';

  Future<void> _ensureGoogleInitialized() => _googleInit ??=
      GoogleSignIn.instance.initialize(serverClientId: _googleServerClientId);

  Future<UserModel?> getProfile(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return _fromFirestore(snapshot.id, snapshot.data()!);
  }

  Future<UserModel?> restoreSession() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    await user.reload();
    final refreshedUser = _auth.currentUser;
    if (refreshedUser == null) return null;

    var profile = await getProfile(refreshedUser.uid);
    if (profile != null && !profile.isActive) {
      await _auth.signOut();
      return null;
    }
    final email = refreshedUser.email;
    if (profile != null &&
        refreshedUser.emailVerified &&
        email != null &&
        profile.email != email) {
      await refreshedUser.getIdToken(true);
      await _firestore.collection('users').doc(refreshedUser.uid).update({
        'email': email,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      profile = await getProfile(refreshedUser.uid);
    }
    return profile;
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

  try {
    credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  } on FirebaseAuthException catch (loginError) {
    if (['invalid-credential', 'wrong-password', 'user-not-found']
        .contains(loginError.code)) {
      throw error;
    }
    rethrow;
  }
}

    final uid = credential.user?.uid;
    if (uid == null) {
      throw StateError('Firebase Auth không trả về tài khoản.');
    }

    final existing = await getProfile(uid);

    if (existing != null) {
      await _auth.signOut();

      throw FirebaseAuthException(
        code: 'email-already-in-use',
        message: 'Email này đã được đăng ký.',
      );
    }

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
      'walletBalance': 0,
      'createdAt': now,
      'updatedAt': now,
    });
    await credential.user?.updateDisplayName(fullName);
    return (await getProfile(uid)) ?? profile;
  }

  Future<void> logout() async {
    await _auth.signOut();

    if (_googleInit != null) {
      try {
        await _googleInit;
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }

  Future<bool> updateProfile({
    required String uid,
    required String fullName,
    String? title,
    required String phone,
    required String email,
  }) async {
    final user = _auth.currentUser;
    if (user == null || user.uid != uid) {
      throw StateError('Không tìm thấy tài khoản đang đăng nhập.');
    }

    final normalizedEmail = email.trim();
    final emailChangePending =
        normalizedEmail.toLowerCase() != user.email?.toLowerCase();
    if (emailChangePending) {
      await user.verifyBeforeUpdateEmail(normalizedEmail);
    }

    final normalizedTitle = title?.trim() ?? '';
    await _firestore.collection('users').doc(uid).update({
      'fullName': fullName,
      'phone': phone,
      if (normalizedTitle.isNotEmpty) 'title': normalizedTitle,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await user.updateDisplayName(fullName);
    return emailChangePending;
  }

  bool get hasPasswordProvider =>
      _auth.currentUser?.providerData.any(
        (provider) => provider.providerId == EmailAuthProvider.PROVIDER_ID,
      ) ??
      false;

  bool get hasGoogleProvider =>
      _auth.currentUser?.providerData.any(
        (provider) => provider.providerId == GoogleAuthProvider.PROVIDER_ID,
      ) ??
      false;

  Future<void> reauthenticateWithPassword(String password) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw StateError('Không tìm thấy tài khoản đang đăng nhập.');
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );
    await user.reauthenticateWithCredential(credential);
  }

  GoogleAuthProvider _buildGoogleProvider() {
    return GoogleAuthProvider()
      ..addScope('email')
      ..addScope('profile')
      ..setCustomParameters({'prompt': 'select_account'});
  }

  bool _shouldFallbackToProviderFlow(GoogleSignInException error) {
    return error.code != GoogleSignInExceptionCode.canceled &&
        error.code != GoogleSignInExceptionCode.interrupted;
  }

  Future<UserCredential> _signInWithGoogleCredentialOrProvider() async {
    try {
      await _ensureGoogleInitialized();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        throw StateError('Không lấy được Google ID Token.');
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      return await _auth.signInWithCredential(credential);
    } on GoogleSignInException catch (error) {
      if (!_shouldFallbackToProviderFlow(error)) rethrow;
      return _auth.signInWithProvider(_buildGoogleProvider());
    }
  }

  Future<void> reauthenticateWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Không tìm thấy tài khoản đang đăng nhập.');
    }

    try {
      await _ensureGoogleInitialized();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        throw StateError('Không lấy được Google ID Token để xác minh.');
      }

      await user.reauthenticateWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    } on GoogleSignInException catch (error) {
      if (!_shouldFallbackToProviderFlow(error)) rethrow;
      await user.reauthenticateWithProvider(_buildGoogleProvider());
    }
  }

  static String normalizePhone(String phone) {
    return phone.replaceAll(RegExp(r'[\s\-\(\)]'), '').trim();
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await reauthenticateWithPassword(oldPassword);
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Không tìm thấy tài khoản đang đăng nhập.');
    }
    await user.updatePassword(newPassword);
  }

  Future<String> resetPasswordToRegisteredPhone({
    required String confirmedPhone,
    String? fallbackPhone,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Không tìm thấy tài khoản đang đăng nhập.');
    }

    final profile = await getProfile(user.uid);
    final registeredPhone =
        (profile?.phone?.trim().isNotEmpty ?? false)
            ? profile!.phone!
            : (fallbackPhone ?? '');
    final expected = normalizePhone(registeredPhone);
    final actual = normalizePhone(confirmedPhone);

    if (expected.isEmpty) {
      throw ArgumentError(
        'Tài khoản chưa có số điện thoại đăng ký. Vui lòng cập nhật ở mục Thông tin liên hệ.',
      );
    }
    if (actual != expected) {
      throw ArgumentError(
        'Số điện thoại xác nhận không khớp với số đã đăng ký.',
      );
    }
    if (expected.length < 6) {
      throw ArgumentError(
        'Số điện thoại đăng ký phải có ít nhất 6 ký tự để đặt làm mật khẩu.',
      );
    }

    await user.updatePassword(expected);
    return expected;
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

  Future<UserModel> loginWithGoogle() async {
  final result = await _signInWithGoogleCredentialOrProvider();
  final user = result.user;

  if (user == null) {
    throw StateError('Đăng nhập Google thất bại.');
  }

  try {
    final uid = user.uid;
    final doc = _firestore.collection('users').doc(uid);

    // Chỉ tạo hồ sơ nếu chưa tồn tại
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(doc);

      if (!snapshot.exists) {
        final rawName = (user.displayName ?? '').trim();
        final safeName = rawName.isEmpty
            ? 'Lữ khách'
            : (rawName.length > 100 ? rawName.substring(0, 100) : rawName);
        final rawPhone = (user.phoneNumber ?? '').trim();
        final safePhone =
            rawPhone.length > 20 ? rawPhone.substring(0, 20) : rawPhone;
        final photoUrl = user.photoURL?.trim();

        transaction.set(doc, {
          'fullName': safeName,
          'email': (user.email ?? '').trim(),
          'phone': safePhone,
          'avatarUrl':
              (photoUrl != null && photoUrl.isNotEmpty) ? photoUrl : null,
          'role': 'TRAVELER',
          'status': 'ACTIVE',
          'userCode':
              '#VDK-${DateTime.now().millisecondsSinceEpoch % 10000}',
          'title': 'Hội viên Lữ Hành',
          'memberTier': 'ĐỒNG',
          'rewardPoints': 0,
          'walletBalance': 0,
          'subRole': 'TRAVELER',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    });

    final profile = await getProfile(uid);

    if (profile == null) {
      throw StateError('Không tìm thấy hồ sơ người dùng.');
    }

    if (!profile.isActive) {
      throw StateError('Tài khoản đang bị khóa.');
    }

    return profile;
  } catch (_) {
    await _auth.signOut();
    rethrow;
  }
}
}
