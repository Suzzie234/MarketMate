import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role;           // 'farmer' or 'buyer'
  final String? phone;
  final String? location;
  final double? latitude;
  final double? longitude;
  final double rating;
  final int totalRatings;
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.location,
    this.latitude,
    this.longitude,
    this.rating = 0.0,
    this.totalRatings = 0,
    required this.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'buyer',
      phone: data['phone'],
      location: data['location'],
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      totalRatings: data['totalRatings'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'email': email,
    'role': role,
    'phone': phone,
    'location': location,
    'latitude': latitude,
    'longitude': longitude,
    'rating': rating,
    'totalRatings': totalRatings,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  UserModel copyWith({
    String? name, String? phone, String? location,
    double? latitude, double? longitude,
  }) => UserModel(
    uid: uid, email: email, role: role,
    createdAt: createdAt,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    location: location ?? this.location,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    rating: rating, totalRatings: totalRatings,
  );
}