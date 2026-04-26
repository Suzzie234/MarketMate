import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/product_model.dart';
import '../models/order_model.dart';

class ProductProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  List<ProductModel> _farmerProducts = [];
  List<ProductModel> _allProducts = [];
  List<OrderModel> _recentOrders = [];
  final List<ProductModel> _cart = [];
  bool _isLoading = false;
  String? _error;

  List<ProductModel> get farmerProducts => _farmerProducts;
  List<ProductModel> get allProducts => _allProducts;
  List<OrderModel> get recentOrders => _recentOrders;
  List<ProductModel> get cart => _cart;
  int get cartCount => _cart.length;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // ── Farmer: load own products 

  Future<void> loadFarmerProducts() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final snap = await _db
          .collection('products')
          .where('farmerId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .get();
      _farmerProducts =
          snap.docs.map((d) => ProductModel.fromFirestore(d)).toList();
      await _loadRecentOrders(uid);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Buyer: load all available products 

  Future<void> loadAllProducts() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final snap = await _db
          .collection('products')
          .where('isAvailable', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();
      _allProducts =
          snap.docs.map((d) => ProductModel.fromFirestore(d)).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Farmer: load all orders
  Future<void> _loadRecentOrders(String farmerId) async {
    final snap = await _db
        .collection('orders')
        .where('farmerId', isEqualTo: farmerId)
        .orderBy('createdAt', descending: true)
        .limit(5)
        .get();
    _recentOrders =
        snap.docs.map((d) => OrderModel.fromFirestore(d)).toList();
  }

  Future<void> loadAllFarmerOrders() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    _isLoading = true;
    notifyListeners();
    try {
      final snap = await _db
          .collection('orders')
          .where('farmerId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .get();
      _recentOrders =
          snap.docs.map((d) => OrderModel.fromFirestore(d)).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Cart 

  void addToCart(ProductModel product) {
    final existing = _cart.indexWhere((p) => p.id == product.id);
    if (existing == -1) _cart.add(product);
    notifyListeners();
  }

  // Adds product with an explicit quantity; stored as a quantity-aware entry
  // using copyWith so the cart screen can read the chosen qty directly.
  void addToCartWithQty(ProductModel product, int qty) {
    final existing = _cart.indexWhere((p) => p.id == product.id);
    final entry = product.copyWith(quantity: qty);
    if (existing == -1) {
      _cart.add(entry);
    } else {
      _cart[existing] = entry; // replace with new qty
    }
    notifyListeners();
  }

  void removeFromCart(String productId) {
    _cart.removeWhere((p) => p.id == productId);
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  // ── Product actions

  Future<void> deleteProduct(String productId) async {
    await _db.collection('products').doc(productId).delete();
    _farmerProducts.removeWhere((p) => p.id == productId);
    notifyListeners();
  }

  Future<void> toggleAvailability(ProductModel product) async {
    final updated = product.copyWith(isAvailable: !product.isAvailable);
    await _db
        .collection('products')
        .doc(product.id)
        .update({'isAvailable': updated.isAvailable});
    final idx = _farmerProducts.indexWhere((p) => p.id == product.id);
    if (idx != -1) {
      _farmerProducts[idx] = updated;
      notifyListeners();
    }
  }

  // ── Order actions

  Future<void> updateOrderStatus(String orderId, String status) async {
    await _db.collection('orders').doc(orderId).update({
      'status': status,
      'updatedAt': Timestamp.now(),
    });
    final idx = _recentOrders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      _recentOrders[idx] = _recentOrders[idx].copyWith(status: status);
      notifyListeners();
    }
  }

  // ── Buyer: place a single order ───────────────────────────────────────────

  Future<void> placeOrder({
    required ProductModel product,
    required int quantity,
    required String buyerName,
    required String buyerPhone,
    String? pickupLocation,
    String? notes,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Not logged in');

    final now = Timestamp.now();
    await _db.collection('orders').add({
      'buyerId': uid,
      'buyerName': buyerName,
      'buyerPhone': buyerPhone,
      'farmerId': product.farmerId,
      'productId': product.id,
      'productName': product.name,
      'quantity': quantity,
      'unit': product.unit,
      'unitPrice': product.price,
      'totalPrice': product.price * quantity,
      'negotiatedPrice': null,
      'status': 'pending',
      'pickupLocation': pickupLocation ?? product.locationName,
      'notes': notes,
      'createdAt': now,
      'updatedAt': now,
    });
  }
}