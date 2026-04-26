import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String id;
  final String farmerId;
  final String farmerName;
  final String name;
  final String category;
  final double price;
  final String unit; // 'kg', 'cob', 'bunch', 'bag'
  final int quantity;
  final String description;
  final String? imageUrl;
  final String locationName;
  final double? latitude;
  final double? longitude;
  final bool isAvailable;
  final int orderCount;
  final bool isSynced; // false = created offline, pending sync
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProductModel({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.name,
    required this.category,
    required this.price,
    required this.unit,
    required this.quantity,
    required this.description,
    this.imageUrl,
    required this.locationName,
    this.latitude,
    this.longitude,
    this.isAvailable = true,
    this.orderCount = 0,
    this.isSynced = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ProductModel(
      id: doc.id,
      farmerId: d['farmerId'] ?? '',
      farmerName: d['farmerName'] ?? '',
      name: d['name'] ?? '',
      category: d['category'] ?? '',
      price: (d['price'] as num?)?.toDouble() ?? 0,
      unit: d['unit'] ?? 'kg',
      quantity: d['quantity'] ?? 0,
      description: d['description'] ?? '',
      imageUrl: d['imageUrl'],
      locationName: d['locationName'] ?? '',
      latitude: (d['latitude'] as num?)?.toDouble(),
      longitude: (d['longitude'] as num?)?.toDouble(),
      isAvailable: d['isAvailable'] ?? true,
      orderCount: d['orderCount'] ?? 0,
      isSynced: true,
      createdAt: (d['createdAt'] as Timestamp).toDate(),
      updatedAt: (d['updatedAt'] as Timestamp).toDate(),
    );
  }

  // For local Hive/sqflite storage (offline)
  factory ProductModel.fromMap(Map<String, dynamic> d) {
    return ProductModel(
      id: d['id'] ?? '',
      farmerId: d['farmerId'] ?? '',
      farmerName: d['farmerName'] ?? '',
      name: d['name'] ?? '',
      category: d['category'] ?? '',
      price: (d['price'] as num?)?.toDouble() ?? 0,
      unit: d['unit'] ?? 'kg',
      quantity: d['quantity'] ?? 0,
      description: d['description'] ?? '',
      imageUrl: d['imageUrl'],
      locationName: d['locationName'] ?? '',
      latitude: (d['latitude'] as num?)?.toDouble(),
      longitude: (d['longitude'] as num?)?.toDouble(),
      isAvailable: d['isAvailable'] == 1 || d['isAvailable'] == true,
      orderCount: d['orderCount'] ?? 0,
      isSynced: d['isSynced'] == 1 || d['isSynced'] == true,
      createdAt: DateTime.parse(d['createdAt']),
      updatedAt: DateTime.parse(d['updatedAt']),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'farmerId': farmerId,
        'farmerName': farmerName,
        'name': name,
        'category': category,
        'price': price,
        'unit': unit,
        'quantity': quantity,
        'description': description,
        'imageUrl': imageUrl,
        'locationName': locationName,
        'latitude': latitude,
        'longitude': longitude,
        'isAvailable': isAvailable,
        'orderCount': orderCount,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  Map<String, dynamic> toMap() => {
        'id': id,
        'farmerId': farmerId,
        'farmerName': farmerName,
        'name': name,
        'category': category,
        'price': price,
        'unit': unit,
        'quantity': quantity,
        'description': description,
        'imageUrl': imageUrl,
        'locationName': locationName,
        'latitude': latitude,
        'longitude': longitude,
        'isAvailable': isAvailable ? 1 : 0,
        'orderCount': orderCount,
        'isSynced': isSynced ? 1 : 0,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  ProductModel copyWith({
    int? quantity,
    double? price,
    bool? isAvailable,
    String? imageUrl,
    bool? isSynced,
  }) =>
      ProductModel(
        id: id,
        farmerId: farmerId,
        farmerName: farmerName,
        name: name,
        category: category,
        unit: unit,
        description: description,
        locationName: locationName,
        latitude: latitude,
        longitude: longitude,
        orderCount: orderCount,
        createdAt: createdAt,
        price: price ?? this.price,
        quantity: quantity ?? this.quantity,
        isAvailable: isAvailable ?? this.isAvailable,
        imageUrl: imageUrl ?? this.imageUrl,
        isSynced: isSynced ?? this.isSynced,
        updatedAt: DateTime.now(),
      );
}