
import 'package:cloud_firestore/cloud_firestore.dart';

class Listing {
  final String id;
  final String ownerId;
  final String title;
  final String description;
  final String category;
  final String village;
  final double price;
  final String priceUnit;
  final List<String> imageUrls;
  final bool isAvailable;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Listing({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.category,
    required this.village,
    required this.price,
    required this.priceUnit,
    this.imageUrls = const [],
    this.isAvailable = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Listing.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    DateTime readDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return Listing(
      id: id,
      ownerId: map['ownerId']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      village: map['village']?.toString() ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      priceUnit: map['priceUnit']?.toString() ?? 'day',
      imageUrls: List<String>.from(map['imageUrls'] ?? []),
      isAvailable: map['isAvailable'] as bool? ?? true,
      createdAt: readDate(map['createdAt']),
      updatedAt: readDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'title': title,
      'description': description,
      'category': category,
      'village': village,
      'price': price,
      'priceUnit': priceUnit,
      'imageUrls': imageUrls,
      'isAvailable': isAvailable,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  Listing copyWith({
    String? title,
    String? description,
    String? category,
    String? village,
    double? price,
    String? priceUnit,
    List<String>? imageUrls,
    bool? isAvailable,
    DateTime? updatedAt,
  }) {
    return Listing(
      id: id,
      ownerId: ownerId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      village: village ?? this.village,
      price: price ?? this.price,
      priceUnit: priceUnit ?? this.priceUnit,
      imageUrls: imageUrls ?? this.imageUrls,
      isAvailable: isAvailable ?? this.isAvailable,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
