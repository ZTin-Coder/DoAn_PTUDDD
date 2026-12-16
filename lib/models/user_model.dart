import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/utils/app_constants.dart';

class UserModel {
  final int? userId;
  final String? firebaseUid;
  final String email;
  final String passwordHash;
  final String fullName;
  final String? phone;
  final String? avatarPath;
  final String role; // 'TRAVELER' | 'ADMIN'
  final String status; // 'ACTIVE' | 'BLOCKED'
  final String createdAt;
  final String updatedAt;
  final String userCode;
  final String title;
  final String memberTier;
  final int rewardPoints;
  final double walletBalance;
  final String subRole;
  final bool isPrimaryAdmin;

  const UserModel({
    this.userId,
    this.firebaseUid,
    required this.email,
    required this.passwordHash,
    required this.fullName,
    this.phone,
    this.avatarPath,
    this.role = 'TRAVELER',
    this.status = 'ACTIVE',
    required this.createdAt,
    required this.updatedAt,
    this.userCode = '#VDK-001',
    this.title = 'Hội viên Lữ Hành',
    this.memberTier = 'VÀNG',
    this.rewardPoints = 0,
    this.walletBalance = 1500000,
    this.subRole = 'TRAVELER',
    this.isPrimaryAdmin = false,
  });

  bool get isAdmin => role.toUpperCase() == 'ADMIN';
  bool get isActive => status.toUpperCase() == 'ACTIVE';
  bool get canBeDemotedFromAdmin => isAdmin && !isPrimaryAdmin;

  static bool resolvePrimaryAdmin({required String email, Object? flag}) {
    return flag == true ||
        email.trim().toLowerCase() == AppConstants.primaryAdminEmail;
  }

  static String _normalizeRole(Object? value) {
    return value is String && value.toUpperCase() == 'ADMIN'
        ? 'ADMIN'
        : 'TRAVELER';
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    final email = (map['Email'] ?? '') as String;
    return UserModel(
      userId: map['UserID'] as int?,
      firebaseUid: map['FirebaseUID'] as String?,
      email: email,
      passwordHash: (map['PasswordHash'] ?? '') as String,
      fullName: (map['FullName'] ?? '') as String,
      phone: map['Phone'] as String?,
      avatarPath: map['AvatarPath'] as String?,
      role: _normalizeRole(map['Role']),
      status: (map['Status'] ?? 'ACTIVE') as String,
      createdAt: (map['CreatedAt'] ?? '') as String,
      updatedAt: (map['UpdatedAt'] ?? '') as String,
      userCode: (map['UserCode'] ?? '#VDK-001') as String,
      title: (map['Title'] ?? 'Travel Blogger & Nhiếp ảnh gia') as String,
      memberTier: (map['MemberTier'] ?? 'VÀNG') as String,
      rewardPoints: (map['RewardPoints'] as num?)?.toInt() ?? 0,
      walletBalance: (map['WalletBalance'] as num?)?.toDouble() ?? 1500000.0,
      subRole: (map['SubRole'] ?? 'TRAVELER') as String,
      isPrimaryAdmin: resolvePrimaryAdmin(
        email: email,
        flag: map['IsPrimaryAdmin'],
      ),
    );
  }

  factory UserModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    final email = (data['email'] ?? '') as String;
    return UserModel(
      firebaseUid: documentId,
      email: email,
      passwordHash: '',
      fullName: (data['fullName'] ?? '') as String,
      phone: data['phone'] as String?,
      avatarPath: data['avatarUrl'] as String?,
      role: _normalizeRole(data['role']),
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
      isPrimaryAdmin: resolvePrimaryAdmin(
        email: email,
        flag: data['isPrimaryAdmin'],
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (userId != null) 'UserID': userId,
      if (firebaseUid != null) 'FirebaseUID': firebaseUid,
      'Email': email,
      'PasswordHash': passwordHash,
      'FullName': fullName,
      'Phone': phone,
      'AvatarPath': avatarPath,
      'Role': _normalizeRole(role),
      'Status': status,
      'CreatedAt': createdAt,
      'UpdatedAt': updatedAt,
      'UserCode': userCode,
      'Title': title,
      'MemberTier': memberTier,
      'RewardPoints': rewardPoints,
      'WalletBalance': walletBalance,
      'SubRole': subRole,
    };
  }

  Map<String, dynamic> toFirestore() {
    return {
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'avatarUrl': avatarPath,
      'role': _normalizeRole(role),
      'status': status,
      'userCode': userCode,
      'title': title,
      'memberTier': memberTier,
      'rewardPoints': rewardPoints,
      'walletBalance': walletBalance,
      'subRole': subRole,
    };
  }

  UserModel copyWith({
    int? userId,
    String? firebaseUid,
    String? email,
    String? passwordHash,
    String? fullName,
    String? phone,
    String? avatarPath,
    String? role,
    String? status,
    String? createdAt,
    String? updatedAt,
    String? userCode,
    String? title,
    String? memberTier,
    int? rewardPoints,
    double? walletBalance,
    String? subRole,
    bool? isPrimaryAdmin,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      firebaseUid: firebaseUid ?? this.firebaseUid,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      avatarPath: avatarPath ?? this.avatarPath,
      role: _normalizeRole(role ?? this.role),
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userCode: userCode ?? this.userCode,
      title: title ?? this.title,
      memberTier: memberTier ?? this.memberTier,
      rewardPoints: rewardPoints ?? this.rewardPoints,
      walletBalance: walletBalance ?? this.walletBalance,
      subRole: subRole ?? this.subRole,
      isPrimaryAdmin: isPrimaryAdmin ?? this.isPrimaryAdmin,
    );
  }
}
