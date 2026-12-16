import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewModel {
  final int? reviewId;
  final String? firestoreId;
  final int revision;
  final int moderationVersion;
  String? get documentId => firestoreId ?? reviewId?.toString();
  final int destinationId;
  final int userId;
  final String? firebaseUid;
  final int rating; // 1..5
  final String comment;
  final String? imagePath; // Danh sách URL cách nhau dấu phẩy
  final String? visitDate;
  final String status; // 'PENDING' | 'VISIBLE' | 'HIDDEN'
  final String? moderationNote; // Lý do admin ẩn (hiển thị cho khách)
  final String? aiNote; // Kết quả AI pre-check (chỉ admin xem)
  final String createdAt;
  final String updatedAt;

  // Extended columns for UI5 & UI16
  final int? orderId;
  final double sceneryRating;
  final double serviceRating;
  final double foodRating;
  final double safetyRating;
  final String tripType; // 'Gia đình' | 'Cặp đôi' | 'Đi một mình'
  final String reviewerLocation;
  final String badgeTag;
  final int helpfulCount;
  final int replyCount;
  final String? replyContent;
  final int isRewarded;

  // Joined user fields
  final String? userFullName;
  final String? userAvatar;
  final String? destinationName;

  const ReviewModel({
    this.reviewId,
    this.firestoreId,
    this.revision = 0,
    this.moderationVersion = 0,
    required this.destinationId,
    required this.userId,
    this.firebaseUid,
    required this.rating,
    required this.comment,
    this.imagePath,
    this.visitDate,
    this.status = 'VISIBLE',
    this.moderationNote,
    this.aiNote,
    required this.createdAt,
    required this.updatedAt,
    this.orderId,
    this.sceneryRating = 5.0,
    this.serviceRating = 5.0,
    this.foodRating = 5.0,
    this.safetyRating = 5.0,
    this.tripType = 'Cặp đôi',
    this.reviewerLocation = 'Hà Nội',
    this.badgeTag = 'Hành trình 3N2Đ',
    this.helpfulCount = 0,
    this.replyCount = 0,
    this.replyContent,
    this.isRewarded = 0,
    this.userFullName,
    this.userAvatar,
    this.destinationName,
  });

  List<String> get imageList {
    if (imagePath == null || imagePath!.trim().isEmpty) return [];
    return imagePath!
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  factory ReviewModel.fromMap(Map<String, dynamic> map) {
    return ReviewModel(
      reviewId: map['ReviewID'] as int?,
      destinationId: (map['DestinationID'] as num).toInt(),
      userId: (map['UserID'] as num?)?.toInt() ?? 0,
      firebaseUid: map['FirebaseUID'] as String?,
      rating: (map['Rating'] as num?)?.toInt() ?? 5,
      comment: (map['Comment'] ?? '') as String,
      imagePath: map['ImagePath'] as String?,
      visitDate: map['VisitDate'] as String?,
      status: (map['Status'] ?? 'VISIBLE') as String,
      moderationNote: map['ModerationNote'] as String?,
      createdAt: (map['CreatedAt'] ?? '') as String,
      updatedAt: (map['UpdatedAt'] ?? '') as String,
      orderId: map['OrderID'] as int?,
      sceneryRating: (map['SceneryRating'] as num?)?.toDouble() ?? 5.0,
      serviceRating: (map['ServiceRating'] as num?)?.toDouble() ?? 5.0,
      foodRating: (map['FoodRating'] as num?)?.toDouble() ?? 5.0,
      safetyRating: (map['SafetyRating'] as num?)?.toDouble() ?? 5.0,
      tripType: (map['TripType'] ?? 'Cặp đôi') as String,
      reviewerLocation: (map['ReviewerLocation'] ?? 'Hà Nội') as String,
      badgeTag: (map['BadgeTag'] ?? 'Hành trình 3N2Đ') as String,
      helpfulCount: (map['HelpfulCount'] as num?)?.toInt() ?? 0,
      replyCount: (map['ReplyCount'] as num?)?.toInt() ?? 0,
      replyContent: map['ReplyContent'] as String?,
      isRewarded: (map['IsRewarded'] as num?)?.toInt() ?? 0,
      userFullName: map['UserFullName'] as String?,
      userAvatar: map['UserAvatar'] as String?,
      destinationName: map['DestinationName'] as String?,
    );
  }

  factory ReviewModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    final createdAt = data['createdAt'];
    final updatedAt = data['updatedAt'];
    return ReviewModel(
      reviewId: (data['legacyId'] as num?)?.toInt() ?? int.tryParse(documentId),
      firestoreId: documentId,
      revision: (data['revision'] as num?)?.toInt() ?? 0,
      moderationVersion: (data['moderationVersion'] as num?)?.toInt() ?? 0,
      destinationId: (data['destinationId'] as num?)?.toInt() ?? 0,
      userId: 0,
      firebaseUid: data['userId'] as String?,
      rating: (data['rating'] as num?)?.toInt() ?? 5,
      comment: (data['comment'] ?? '') as String,
      imagePath: (data['imageUrl'] as String?) ??
          (data['imagePaths'] as List?)?.whereType<String>().join(','),
      visitDate: data['visitDate'] as String?,
      status: (data['status'] ?? 'PENDING') as String,
      moderationNote: data['moderationNote'] as String?,
      aiNote: data['aiNote'] as String?,
      createdAt:
          createdAt is Timestamp ? createdAt.toDate().toIso8601String() : '',
      updatedAt:
          updatedAt is Timestamp ? updatedAt.toDate().toIso8601String() : '',
      orderId: (data['orderId'] as num?)?.toInt(),
      sceneryRating: (data['sceneryRating'] as num?)?.toDouble() ?? 5,
      serviceRating: (data['serviceRating'] as num?)?.toDouble() ?? 5,
      foodRating: (data['foodRating'] as num?)?.toDouble() ?? 5,
      safetyRating: (data['safetyRating'] as num?)?.toDouble() ?? 5,
      tripType: (data['tripType'] ?? 'Cặp đôi') as String,
      reviewerLocation: (data['reviewerLocation'] ?? 'Hà Nội') as String,
      badgeTag: (data['badgeTag'] ?? 'Hành trình đã xác thực') as String,
      helpfulCount: (data['helpfulCount'] as num?)?.toInt() ?? 0,
      replyCount: (data['replyCount'] as num?)?.toInt() ?? 0,
      replyContent: data['replyContent'] as String?,
      isRewarded: data['isRewarded'] == true ? 1 : 0,
      userFullName: data['userName'] as String?,
      userAvatar: data['userAvatar'] as String?,
      destinationName: data['destinationName'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'legacyId': reviewId,
      'revision': revision,
      'moderationVersion': moderationVersion,
      'destinationId': destinationId,
      'userId': firebaseUid,
      'userName': userFullName,
      'userAvatar': userAvatar,
      'destinationName': destinationName,
      'rating': rating,
      'comment': comment,
      'imageUrl': imagePath,
      'visitDate': visitDate,
      'status': status,
      'moderationNote': moderationNote,
      'aiNote': aiNote,
      'orderId': orderId,
      'sceneryRating': sceneryRating,
      'serviceRating': serviceRating,
      'foodRating': foodRating,
      'safetyRating': safetyRating,
      'tripType': tripType,
      'reviewerLocation': reviewerLocation,
      'badgeTag': badgeTag,
      'helpfulCount': helpfulCount,
      'replyCount': replyCount,
      'replyContent': replyContent,
      'isRewarded': isRewarded == 1,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      if (reviewId != null) 'ReviewID': reviewId,
      'DestinationID': destinationId,
      'UserID': userId,
      'Rating': rating,
      'Comment': comment,
      'ImagePath': imagePath,
      'VisitDate': visitDate,
      'Status': status,
      'ModerationNote': moderationNote,
      'CreatedAt': createdAt,
      'UpdatedAt': updatedAt,
      'OrderID': orderId,
      'SceneryRating': sceneryRating,
      'ServiceRating': serviceRating,
      'FoodRating': foodRating,
      'SafetyRating': safetyRating,
      'TripType': tripType,
      'ReviewerLocation': reviewerLocation,
      'BadgeTag': badgeTag,
      'HelpfulCount': helpfulCount,
      'ReplyCount': replyCount,
      'ReplyContent': replyContent,
      'IsRewarded': isRewarded,
      'UserFullName': userFullName,
      'UserAvatar': userAvatar,
      'DestinationName': destinationName,
    };
  }
}
