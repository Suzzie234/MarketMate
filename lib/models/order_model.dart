import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String id;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;
  final String farmerId;
  final String productId;
  final String productName;
  final int quantity;
  final String unit;
  final double unitPrice;
  final double totalPrice;
  final double? negotiatedPrice;
  final String status; // pending, confirmed, ready, completed, cancelled
  final String? pickupLocation;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OrderModel({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
    required this.farmerId,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.totalPrice,
    this.negotiatedPrice,
    required this.status,
    this.pickupLocation,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return OrderModel(
      id: doc.id,
      buyerId: d['buyerId'] ?? '',
      buyerName: d['buyerName'] ?? '',
      buyerPhone: d['buyerPhone'] ?? '',
      farmerId: d['farmerId'] ?? '',
      productId: d['productId'] ?? '',
      productName: d['productName'] ?? '',
      quantity: d['quantity'] ?? 0,
      unit: d['unit'] ?? 'kg',
      unitPrice: (d['unitPrice'] as num?)?.toDouble() ?? 0,
      totalPrice: (d['totalPrice'] as num?)?.toDouble() ?? 0,
      negotiatedPrice: (d['negotiatedPrice'] as num?)?.toDouble(),
      status: d['status'] ?? 'pending',
      pickupLocation: d['pickupLocation'],
      notes: d['notes'],
      createdAt: (d['createdAt'] as Timestamp).toDate(),
      updatedAt: (d['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'buyerId': buyerId,
        'buyerName': buyerName,
        'buyerPhone': buyerPhone,
        'farmerId': farmerId,
        'productId': productId,
        'productName': productName,
        'quantity': quantity,
        'unit': unit,
        'unitPrice': unitPrice,
        'totalPrice': totalPrice,
        'negotiatedPrice': negotiatedPrice,
        'status': status,
        'pickupLocation': pickupLocation,
        'notes': notes,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  OrderModel copyWith({String? status, double? negotiatedPrice}) => OrderModel(
        id: id,
        buyerId: buyerId,
        buyerName: buyerName,
        buyerPhone: buyerPhone,
        farmerId: farmerId,
        productId: productId,
        productName: productName,
        quantity: quantity,
        unit: unit,
        unitPrice: unitPrice,
        totalPrice: totalPrice,
        pickupLocation: pickupLocation,
        notes: notes,
        createdAt: createdAt,
        status: status ?? this.status,
        negotiatedPrice: negotiatedPrice ?? this.negotiatedPrice,
        updatedAt: DateTime.now(),
      );
}