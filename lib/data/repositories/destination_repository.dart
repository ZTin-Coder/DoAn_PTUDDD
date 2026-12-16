import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:viet_du_ky/models/category_model.dart';
import 'package:viet_du_ky/models/destination_image_model.dart';
import 'package:viet_du_ky/models/destination_model.dart';
import 'package:viet_du_ky/models/province_model.dart';
import 'package:viet_du_ky/models/ticket_model.dart';
import 'package:viet_du_ky/services/destination_search_filter.dart';

class DestinationRepository {
  static final Random _ticketIdRandom = Random.secure();

  DestinationRepository({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  final FirebaseFirestore? _firestoreOverride;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  int _generateTicketId() {
    final highBits = _ticketIdRandom.nextInt(1 << 25);
    final lowBits = _ticketIdRandom.nextInt(1 << 26);
    return (1 << 52) + (highBits << 26) + lowBits;
  }

  Future<List<DestinationModel>> getDestinations({
    String? keyword,
    String? region,
    bool onlyUnesco = false,
    bool includeHidden = false,
    double? maxPrice,
    String? duration,
    List<String>? travelStyles,
    int? categoryId,
  }) async {
    final query = includeHidden
        ? _firestore.collection('destinations')
        : _firestore
            .collection('destinations')
            .where('status', isEqualTo: 'PUBLISHED');
    final snapshot = await query.get();
    final destinations = snapshot.docs
        .map((doc) => DestinationModel.fromFirestore(doc.id, doc.data()))
        .where((destination) {
      if (!includeHidden &&
          (destination.status != 'PUBLISHED' || destination.isDraft == 1)) {
        return false;
      }
      return DestinationSearchFilter.matches(
        destination,
        keyword: keyword,
        region: region,
        onlyUnesco: onlyUnesco,
        maxPrice: maxPrice,
        duration: duration,
        travelStyles: travelStyles,
        categoryId: categoryId,
      );
    }).toList(growable: false);
    return Future.wait(
      destinations.map(_withTicketStock),
    );
  }

  Stream<List<DestinationModel>> watchPublishedDestinations() {
    return _firestore
        .collection('destinations')
        .where('status', isEqualTo: 'PUBLISHED')
        .snapshots()
        .asyncMap(
      (snapshot) async {
        final destinations = snapshot.docs
            .map(
              (doc) => DestinationModel.fromFirestore(doc.id, doc.data()),
            )
            .where((destination) => destination.isDraft == 0)
            .toList(growable: false);
        return Future.wait(
          destinations.map(_withTicketStock),
        );
      },
    );
  }

  Future<DestinationModel?> getDestinationByLegacyId(int destinationId) async {
    final snapshot = await _firestore
        .collection('destinations')
        .doc(destinationId.toString())
        .get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    final destination =
        DestinationModel.fromFirestore(snapshot.id, snapshot.data()!);
    return _withTicketStock(destination);
  }

  Future<String?> getDestinationImageByLegacyId(int destinationId) async {
    final snapshot = await _firestore
        .collection('destinations')
        .doc(destinationId.toString())
        .get();
    final data = snapshot.data();
    final coverImage = data?['coverImageUrl'];
    if (coverImage is String &&
        (coverImage.startsWith('https://') ||
            coverImage.startsWith('http://'))) {
      return coverImage;
    }

    final images = await getDestinationImages(destinationId);
    for (final image in images) {
      if (image.imagePath.startsWith('https://') ||
          image.imagePath.startsWith('http://')) {
        return image.imagePath;
      }
    }

    if (coverImage is String && coverImage.trim().isNotEmpty) {
      return coverImage;
    }
    for (final image in images) {
      if (image.imagePath.trim().isNotEmpty) return image.imagePath;
    }
    return null;
  }

  Future<String?> getDestinationNameByLegacyId(int destinationId) async {
    final snapshot = await _firestore
        .collection('destinations')
        .doc(destinationId.toString())
        .get();
    final name = snapshot.data()?['name'];
    return name is String && name.trim().isNotEmpty ? name.trim() : null;
  }

  Future<List<DestinationImageModel>> getDestinationImages(
    int destinationId,
  ) async {
    final snapshot = await _firestore
        .collection('destinationImages')
        .where('destinationId', isEqualTo: destinationId)
        .get();
    if (snapshot.docs.isNotEmpty) {
      return snapshot.docs
          .map(
            (doc) => DestinationImageModel.fromFirestore(
              doc.data(),
              destinationId,
            ),
          )
          .toList(growable: false)
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    }

    final destination = await _firestore
        .collection('destinations')
        .doc(destinationId.toString())
        .get();
    final data = destination.data();
    if (data == null) return const [];
    final images = data['images'];
    if (images is! List) return const [];
    return images
        .whereType<Map>()
        .map(
          (image) => DestinationImageModel.fromFirestore(
            Map<String, dynamic>.from(image),
            destinationId,
          ),
        )
        .toList(growable: false)
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  Future<List<TicketModel>> getTicketsForDestination(
    int destinationId,
  ) async {
    final snapshot = await _firestore
        .collection('tickets')
        .where('status', isEqualTo: 'AVAILABLE')
        .where('destinationId', isEqualTo: destinationId)
        .get();
    return snapshot.docs
        .map((doc) => TicketModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
  }

  Future<DestinationModel> _withTicketStock(
    DestinationModel destination,
  ) async {
    final id = destination.destinationId;
    if (id == null) return destination;
    final tickets = await getTicketsForDestination(id);
    final stock = tickets.fold<int>(
      0,
      (total, ticket) => total + ticket.stockQuantity,
    );
    return destination.copyWith(ticketStockQuantity: stock);
  }

  Future<List<ProvinceModel>> getProvinces({bool includeInactive = false}) async {
    final query = includeInactive
        ? _firestore.collection('provinces')
        : _firestore
            .collection('provinces')
            .where('status', isEqualTo: 'ACTIVE');
    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => ProvinceModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
  }

  Future<List<CategoryModel>> getCategories({bool includeInactive = false}) async {
    final query = includeInactive
        ? _firestore.collection('categories')
        : _firestore
            .collection('categories')
            .where('status', isEqualTo: 'ACTIVE');
    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => CategoryModel.fromFirestore(doc.id, doc.data()))
        .toList(growable: false);
  }

  Future<int> createProvince(ProvinceModel province) async {
    return _firestore.runTransaction<int>((transaction) async {
      for (var attempt = 0; attempt < 16; attempt++) {
        final id = Random.secure().nextInt(0x7fffffff) + 1;
        final ref = _firestore.collection('provinces').doc('$id');
        final snapshot = await transaction.get(ref);
        if (snapshot.exists) continue;

        transaction.set(ref, {
          ...province.toFirestore(),
          'legacyId': id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return id;
      }
      throw StateError('Không tạo được ID tỉnh mới sau 16 lần thử.');
    });
  }

  Future<void> updateProvince(ProvinceModel province) async {
    final id = province.provinceId;
    if (id == null) throw ArgumentError('Province must have an ID.');

    await _firestore.collection('provinces').doc('$id').update({
      ...province.toFirestore(),
      'legacyId': id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setProvinceStatus(int provinceId, String status) async {
    await _firestore.collection('provinces').doc('$provinceId').update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<int> createCategory(CategoryModel category) async {
    return _firestore.runTransaction<int>((transaction) async {
      for (var attempt = 0; attempt < 16; attempt++) {
        final id = Random.secure().nextInt(0x7fffffff) + 1;
        final ref = _firestore.collection('categories').doc('$id');
        final snapshot = await transaction.get(ref);
        if (snapshot.exists) continue;

        transaction.set(ref, {
          ...category.toFirestore(),
          'legacyId': id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return id;
      }
      throw StateError('Không tạo được ID danh mục mới sau 16 lần thử.');
    });
  }

  Future<void> updateCategory(CategoryModel category) async {
    final id = category.categoryId;
    if (id == null) throw ArgumentError('Category must have an ID.');

    await _firestore.collection('categories').doc('$id').update({
      ...category.toFirestore(),
      'legacyId': id,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setCategoryStatus(int categoryId, String status) async {
    await _firestore.collection('categories').doc('$categoryId').update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateTicket(TicketModel ticket) async {
    final id = ticket.ticketId;
    if (id == null) throw ArgumentError('Ticket must have an ID.');
    await _firestore.collection('tickets').doc('$id').update({
      'ticketName': ticket.ticketName,
      'description': ticket.description,
      'price': ticket.price.round(),
      'stockQuantity': ticket.stockQuantity,
      'status': ticket.status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> replaceDestinationImages(
    int destinationId,
    List<String> imageUrls,
  ) async {
    final existing = await _firestore
        .collection('destinationImages')
        .where('destinationId', isEqualTo: destinationId)
        .get();
    final batch = _firestore.batch();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    for (var i = 0; i < imageUrls.length; i++) {
      batch.set(
        _firestore.collection('destinationImages').doc('${destinationId}_$i'),
        DestinationImageModel(
          destinationId: destinationId,
          imagePath: imageUrls[i],
          sortOrder: i,
        ).toFirestore()
          ..['updatedAt'] = FieldValue.serverTimestamp(),
      );
    }
    await batch.commit();
  }

  Future<int> createDestination({
    required DestinationModel destination,
    required List<String> galleryPaths,
    double? childPrice,
    int? adultStock,
    int? childStock,
    bool includeAdminMetadata = true,
  }) async {
    final legacyId = DateTime.now().microsecondsSinceEpoch;
    final resolvedAdultStock = adultStock ?? destination.maxCapacity;
    final resolvedChildStock = childStock ?? destination.maxCapacity;
    final resolvedChildPrice =
        childPrice ?? (destination.basePrice * 0.65).roundToDouble();
    final effectiveMaxCapacity = (adultStock != null || childStock != null)
        ? (resolvedAdultStock + resolvedChildStock)
        : destination.maxCapacity;
    final created = destination.copyWith(
      destinationId: legacyId,
      maxCapacity: effectiveMaxCapacity,
    );
    final data = created.toFirestore()
      ..['images'] = galleryPaths
          .asMap()
          .entries
          .map(
            (entry) => {
              'imageUrl': entry.value,
              'sortOrder': entry.key,
            },
          )
          .toList()
      ..['createdAt'] = FieldValue.serverTimestamp()
      ..['updatedAt'] = FieldValue.serverTimestamp();

    final destinationRef =
        _firestore.collection('destinations').doc('$legacyId');
    final adultTicketId = _generateTicketId();
    var childTicketId = _generateTicketId();
    if (adultTicketId == childTicketId) {
      childTicketId = adultTicketId == (1 << 53) - 1
          ? adultTicketId - 1
          : adultTicketId + 1;
    }
    final adultTicketRef =
        _firestore.collection('tickets').doc('$adultTicketId');
    final childTicketRef =
        _firestore.collection('tickets').doc('$childTicketId');
    final metadataRef =
        _firestore.collection('adminDestinationMetadata').doc('$legacyId');

    await _firestore.runTransaction((transaction) async {
      final destinationSnapshot = await transaction.get(destinationRef);
      final adultTicketSnapshot = await transaction.get(adultTicketRef);
      final childTicketSnapshot = await transaction.get(childTicketRef);
      final metadataSnapshot =
          includeAdminMetadata ? await transaction.get(metadataRef) : null;
      if (destinationSnapshot.exists ||
          adultTicketSnapshot.exists ||
          childTicketSnapshot.exists ||
          (metadataSnapshot?.exists ?? false)) {
        throw StateError('Generated Firestore ID already exists.');
      }

      transaction.set(destinationRef, data);
      if (includeAdminMetadata) {
        transaction.set(metadataRef, {
          'managerEmail': destination.managerEmail,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      for (var i = 0; i < galleryPaths.length; i++) {
        final image = DestinationImageModel(
          destinationId: legacyId,
          imagePath: galleryPaths[i],
          sortOrder: i,
        );
        transaction.set(
          _firestore.collection('destinationImages').doc('${legacyId}_$i'),
          image.toFirestore()
            ..['createdAt'] = FieldValue.serverTimestamp()
            ..['updatedAt'] = FieldValue.serverTimestamp(),
        );
      }
      transaction.set(
        adultTicketRef,
        TicketModel(
          ticketId: adultTicketId,
          destinationId: legacyId,
          ticketName: 'Vé người lớn',
          ticketType: 'ADULT',
          price: destination.basePrice,
          stockQuantity: resolvedAdultStock,
        ).toFirestore()
          ..['createdAt'] = FieldValue.serverTimestamp()
          ..['updatedAt'] = FieldValue.serverTimestamp(),
      );
      transaction.set(
        childTicketRef,
        TicketModel(
          ticketId: childTicketId,
          destinationId: legacyId,
          ticketName: 'Vé trẻ em',
          ticketType: 'CHILD',
          price: resolvedChildPrice,
          stockQuantity: resolvedChildStock,
        ).toFirestore()
          ..['createdAt'] = FieldValue.serverTimestamp()
          ..['updatedAt'] = FieldValue.serverTimestamp(),
      );
    });
    return legacyId;
  }

  Future<void> updateDestination(
    DestinationModel destination, {
    bool includeAdminMetadata = true,
  }) async {
    final id = destination.destinationId;
    if (id == null) throw ArgumentError('Destination must have an ID.');
    final data = destination.toFirestore()
      ..remove('images')
      ..['updatedAt'] = FieldValue.serverTimestamp();
    final batch = _firestore.batch();
    batch.set(
      _firestore.collection('destinations').doc('$id'),
      data,
      SetOptions(merge: true),
    );
    if (includeAdminMetadata) {
      batch.set(
        _firestore.collection('adminDestinationMetadata').doc('$id'),
        {
          'managerEmail': destination.managerEmail,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  Future<void> softHideDestination(int destinationId) async {
    await _firestore.collection('destinations').doc('$destinationId').update({
      'status': 'HIDDEN',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
