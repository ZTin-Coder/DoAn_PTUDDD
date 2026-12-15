import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final int? notificationId;
  final String? firestoreId;
  String? get documentId => firestoreId ?? notificationId?.toString();
  final int userId;
  final String? firebaseUid;
  final int? relatedDestinationId;
  final String? relatedDestinationImage;
  final String title;
  final String content;
  final int isRead; // 0 | 1
  final String createdAt;

  // Extended columns for UI15
  final String category; // 'tour' | 'promo' | 'system'
  final String labelTag;
  final int? relatedOrderId;
  final String? relatedWalletTxId;
  final String? ticketCode;
  final String? seatInfo;
  final String? voucherCode;
  final int rewardPoints;
  final String timeGroup; // 'today' | 'yesterday' | 'earlier'

  const NotificationModel({
    this.notificationId,
    this.firestoreId,
    required this.userId,
    this.firebaseUid,
    this.relatedDestinationId,
    this.relatedDestinationImage,
    required this.title,
    required this.content,
    this.isRead = 0,
    required this.createdAt,
    this.category = 'tour',
    this.labelTag = 'Hành trình',
    this.relatedOrderId,
    this.relatedWalletTxId,
    this.ticketCode,
    this.seatInfo,
    this.voucherCode,
    this.rewardPoints = 0,
    this.timeGroup = 'today',
  });

  bool get unread => isRead == 0;

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      notificationId: map['NotificationID'] as int?,
      userId: (map['UserID'] as num).toInt(),
      firebaseUid: map['FirebaseUID'] as String?,
      relatedDestinationId: map['RelatedDestinationID'] as int?,
      relatedDestinationImage: map['RelatedDestinationImage'] as String?,
      title: (map['Title'] ?? '') as String,
      content: (map['Content'] ?? '') as String,
      isRead: (map['IsRead'] as num?)?.toInt() ?? 0,
      createdAt: (map['CreatedAt'] ?? '') as String,
      category: (map['Category'] ?? 'tour') as String,
      labelTag: (map['LabelTag'] ?? 'Hành trình') as String,
      relatedOrderId: map['RelatedOrderID'] as int?,
      ticketCode: map['TicketCode'] as String?,
      seatInfo: map['SeatInfo'] as String?,
      voucherCode: map['VoucherCode'] as String?,
      rewardPoints: (map['RewardPoints'] as num?)?.toInt() ?? 0,
      timeGroup: (map['TimeGroup'] ?? 'today') as String,
    );
  }

  factory NotificationModel.fromFirestore(
    String documentId,
    Map<String, dynamic> data,
  ) {
    final createdAt = data['createdAt'];
    final category = (data['type'] ?? 'system') as String;
    final storedLabelTag = data['labelTag'];
    return NotificationModel(
      firestoreId: documentId,
      notificationId:
          (data['legacyId'] as num?)?.toInt() ?? int.tryParse(documentId),
      userId: 0,
      firebaseUid: data['userId'] as String?,
      relatedDestinationId: (data['relatedDestinationId'] as num?)?.toInt(),
      relatedDestinationImage: data['destinationImage'] as String?,
      title: (data['title'] ?? '') as String,
      content: (data['content'] ?? '') as String,
      isRead: data['isRead'] == true ? 1 : 0,
      createdAt:
          createdAt is Timestamp ? createdAt.toDate().toIso8601String() : '',
      category: category,
      labelTag: storedLabelTag is String && storedLabelTag.isNotEmpty
          ? storedLabelTag
          : category == 'tour'
              ? 'Hành trình'
              : category == 'promo'
                  ? 'Ưu đãi'
                  : 'Hệ thống',
      relatedOrderId: (data['relatedOrderId'] as num?)?.toInt(),
      relatedWalletTxId: data['relatedWalletTxId'] as String?,
      ticketCode: data['ticketCode'] as String?,
      seatInfo: data['seatInfo'] as String?,
      voucherCode: data['voucherCode'] as String?,
      rewardPoints: (data['rewardPoints'] as num?)?.toInt() ?? 0,
      timeGroup: (data['timeGroup'] ?? 'today') as String,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'legacyId': notificationId,
      'userId': firebaseUid,
      'relatedDestinationId': relatedDestinationId,
      'destinationImage': relatedDestinationImage,
      'relatedOrderId': relatedOrderId,
      if (relatedWalletTxId != null) 'relatedWalletTxId': relatedWalletTxId,
      'type': category,
      'title': title,
      'content': content,
      'isRead': isRead == 1,
      'labelTag': labelTag,
      'ticketCode': ticketCode,
      'seatInfo': seatInfo,
      'voucherCode': voucherCode,
      'rewardPoints': rewardPoints,
      'timeGroup': timeGroup,
    };
  }

  Map<String, dynamic> toMap() {
    return {
      if (notificationId != null) 'NotificationID': notificationId,
      'UserID': userId,
      'RelatedDestinationID': relatedDestinationId,
      'RelatedDestinationImage': relatedDestinationImage,
      'Title': title,
      'Content': content,
      'IsRead': isRead,
      'CreatedAt': createdAt,
      'Category': category,
      'LabelTag': labelTag,
      'RelatedOrderID': relatedOrderId,
      'TicketCode': ticketCode,
      'SeatInfo': seatInfo,
      'VoucherCode': voucherCode,
      'RewardPoints': rewardPoints,
      'TimeGroup': timeGroup,
    };
  }
}
