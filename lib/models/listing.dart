
import 'package:cloud_firestore/cloud_firestore.dart';

class Listing {
  final String id;
  final String title;
  final String category;
  final String location;
  final double rent;
  final String unit;
  final String description;
  final String ownerId;
  final String ownerEmail;
  final DateTime? createdAt;

  const Listing({
    required this.id,
    required this.title,
    required this.category,
    required this.location,
    required this.rent,
    required this.unit,
    required this.description,
    required this.ownerId,
    required this.ownerEmail,
    this.createdAt,
  });

  factory Listing.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? {};

    final rawDate = data['createdAt'];
    DateTime? date;

    if (rawDate is Timestamp) {
      date = rawDate.toDate();
    } else if (rawDate is DateTime) {
      date = rawDate;
    }

    return Listing(
      id: document.id,
      title: (data['title'] ?? '').toString(),
      category: (data['category'] ?? '').toString(),
      location: (data['location'] ?? '').toString(),
      rent: _toDouble(data['rent']),
      unit: (data['unit'] ?? 'day').toString(),
      description: (data['description'] ?? '').toString(),
      ownerId: (data['ownerId'] ?? '').toString(),
      ownerEmail: (data['ownerEmail'] ?? '').toString(),
      createdAt: date,
    );
  }

  factory Listing.fromMap(
    Map<String, dynamic> data, {
    String id = '',
  }) {
    final rawDate = data['createdAt'];
    DateTime? date;

    if (rawDate is Timestamp) {
      date = rawDate.toDate();
    } else if (rawDate is DateTime) {
      date = rawDate;
    }

    return Listing(
      id: id,
      title: (data['title'] ?? '').toString(),
      category: (data['category'] ?? '').toString(),
      location: (data['location'] ?? '').toString(),
      rent: _toDouble(data['rent']),
      unit: (data['unit'] ?? 'day').toString(),
      description: (data['description'] ?? '').toString(),
      ownerId: (data['ownerId'] ?? '').toString(),
      ownerEmail: (data['ownerEmail'] ?? '').toString(),
      createdAt: date,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'category': category,
      'location': location,
      'rent': rent,
      'unit': unit,
      'description': description,
      'ownerId': ownerId,
      'ownerEmail': ownerEmail,
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
    };
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }
}
