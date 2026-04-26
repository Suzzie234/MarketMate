import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../providers/product_provider.dart';
import 'cart_screen.dart';
import 'search_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final ProductModel product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;
  String? _farmerPhone;
  bool _loadingPhone = true;

  ProductModel get p => widget.product;

  @override
  void initState() {
    super.initState();
    _fetchFarmerPhone();
  }

  Future<void> _fetchFarmerPhone() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(p.farmerId)
          .get();
      if (doc.exists) {
        setState(() => _farmerPhone = doc.data()?['phone'] as String?);
      }
    } catch (_) {}
    setState(() => _loadingPhone = false);
  }

  void _addToCart() {
    context.read<ProductProvider>().addToCartWithQty(p, _quantity);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$_quantity × ${p.name} added to cart'),
        backgroundColor: const Color(0xFF2D7A4F),
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'View Cart',
          textColor: Colors.white,
          onPressed: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const CartScreen())),
        ),
      ),
    );
  }

  void _showOfferSheet() {
    final offerController =
        TextEditingController(text: p.price.toStringAsFixed(0));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2))),
            ),
            const Text('Make an Offer',
                style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
                'Farmer\'s asking price: ₵${p.price.toStringAsFixed(0)} / ${p.unit}',
                style:
                    TextStyle(fontSize: 13, color: Colors.grey.shade600)),
            const SizedBox(height: 20),
            TextField(
              controller: offerController,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                prefixText: '₵  ',
                prefixStyle: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D7A4F)),
                suffix: Text('/ ${p.unit}',
                    style: const TextStyle(
                        fontSize: 14, color: Colors.grey)),
                filled: true,
                fillColor: const Color(0xFFF0F7F3),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: Color(0xFF2D7A4F), width: 1.5)),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8EC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: const Color(0xFFE8A020).withOpacity(0.4)),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline,
                    size: 14, color: Color(0xFFE8A020)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your offer goes to ${p.farmerName} as a pending order. They can accept or decline.',
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF996800)),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () async {
                  final offerPrice =
                      double.tryParse(offerController.text.trim());
                  if (offerPrice == null || offerPrice <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Enter a valid offer price')));
                    return;
                  }
                  Navigator.pop(ctx);
                  await _submitOffer(offerPrice);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE8A020),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Send Offer',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitOffer(double offerPrice) async {
    final authUser = context.read<AuthProvider>().currentUser;
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (authUser == null || firebaseUser == null) return;

    try {
      final now = Timestamp.now();
      await FirebaseFirestore.instance.collection('orders').add({
        'buyerId': firebaseUser.uid,
        'buyerName': authUser.name,
        'buyerPhone': authUser.phone ?? '',
        'farmerId': p.farmerId,
        'productId': p.id,
        'productName': p.name,
        'quantity': _quantity,
        'unit': p.unit,
        'unitPrice': p.price,
        'totalPrice': offerPrice * _quantity,
        'negotiatedPrice': offerPrice,
        'status': 'pending',
        'pickupLocation': p.locationName,
        'notes':
            'Buyer offer: ₵${offerPrice.toStringAsFixed(0)}/${p.unit}',
        'createdAt': now,
        'updatedAt': now,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Offer sent! Waiting for farmer to respond.'),
        backgroundColor: Color(0xFFE8A020),
        duration: Duration(seconds: 3),
      ));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Failed to send offer. Try again.')));
    }
  }

  void _contactFarmer() {
    if (_farmerPhone == null || _farmerPhone!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Farmer has no contact number listed')));
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2))),
            ),
            CircleAvatar(
              radius: 28,
              backgroundColor: const Color(0xFFEAF3DE),
              child: Text(
                p.farmerName.isNotEmpty
                    ? p.farmerName[0].toUpperCase()
                    : 'F',
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D7A4F)),
              ),
            ),
            const SizedBox(height: 10),
            Text(p.farmerName,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            Text(_farmerPhone!,
                style: TextStyle(
                    color: Colors.grey.shade600, fontSize: 13)),
            const SizedBox(height: 24),
            Row(children: [
              Expanded(
                child: _ContactButton(
                  icon: Icons.phone_outlined,
                  label: 'Call',
                  color: const Color(0xFF2D7A4F),
                  onTap: () async {
                    Navigator.pop(context);
                    final uri = Uri.parse('tel:$_farmerPhone');
                    if (await canLaunchUrl(uri)) launchUrl(uri);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ContactButton(
                  icon: Icons.chat_outlined,
                  label: 'WhatsApp',
                  color: const Color(0xFF25D366),
                  onTap: () async {
                    Navigator.pop(context);
                    final phone =
                        _farmerPhone!.replaceAll(RegExp(r'\D'), '');
                    final uri = Uri.parse(
                        'https://wa.me/$phone?text=${Uri.encodeComponent('Hi ${p.farmerName}, I\'m interested in your ${p.name} listed on MarketMate.')}');
                    if (await canLaunchUrl(uri)) {
                      launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    }
                  },
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  List<ProductModel> _getSimilar() {
    return context
        .read<ProductProvider>()
        .allProducts
        .where((prod) =>
            prod.id != p.id &&
            prod.category.toLowerCase() == p.category.toLowerCase())
        .take(6)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final similar = _getSimilar();
    final totalPrice = p.price * _quantity;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F6),
      body: CustomScrollView(
        slivers: [
          // ── Hero Image AppBar ──────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: const Color(0xFF1A5C38),
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  p.imageUrl != null
                      ? Image.network(p.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _ImagePlaceholder())
                      : _ImagePlaceholder(),
                  // Gradient so back button stays readable
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.center,
                        colors: [
                          Colors.black.withOpacity(0.45),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  // Category badge
                  Positioned(
                    bottom: 14,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2D7A4F),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(children: [
                        const Icon(Icons.sell_outlined,
                            size: 12, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(p.category,
                            style: const TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                  // Stock badge
                  Positioned(
                    bottom: 14,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: p.quantity > 0
                            ? Colors.white
                            : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        p.quantity > 0
                            ? '${p.quantity} ${p.unit} left'
                            : 'Out of stock',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: p.quantity > 0
                                ? const Color(0xFF2D7A4F)
                                : Colors.red),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Name & Price ───────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(p.name,
                            style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₵${p.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2D7A4F)),
                          ),
                          Text('per ${p.unit}',
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Farmer Card ────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: const Color(0xFFEAF3DE),
                        child: Text(
                          p.farmerName.isNotEmpty
                              ? p.farmerName[0].toUpperCase()
                              : 'F',
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2D7A4F)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.farmerName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14)),
                            const SizedBox(height: 2),
                            Row(children: [
                              const Icon(Icons.location_on_outlined,
                                  size: 12, color: Colors.grey),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(p.locationName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey)),
                              ),
                            ]),
                          ],
                        ),
                      ),
                      // Contact button
                      GestureDetector(
                        onTap: _loadingPhone ? null : _contactFarmer,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF3DE),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: _loadingPhone
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 1.5,
                                      color: Color(0xFF2D7A4F)))
                              : const Row(children: [
                                  Icon(Icons.phone_outlined,
                                      size: 14,
                                      color: Color(0xFF2D7A4F)),
                                  SizedBox(width: 5),
                                  Text('Contact',
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF2D7A4F))),
                                ]),
                        ),
                      ),
                    ]),
                  ),
                ),

                // ── Description ────────────────────────────────────────
                if (p.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('About this product',
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(p.description,
                              style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                  height: 1.6)),
                        ],
                      ),
                    ),
                  ),

                // ── Quantity Selector ──────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Quantity',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text(
                              'Total: ₵${totalPrice.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2D7A4F)),
                            ),
                          ],
                        ),
                        Row(children: [
                          _QtyButton(
                            icon: Icons.remove,
                            onTap: _quantity > 1
                                ? () => setState(() => _quantity--)
                                : null,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20),
                            child: Text('$_quantity',
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                          ),
                          _QtyButton(
                            icon: Icons.add,
                            onTap: _quantity < p.quantity
                                ? () => setState(() => _quantity++)
                                : null,
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),

                // ── Similar Products ───────────────────────────────────
                if (similar.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Text('More ${p.category}',
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold)),
                        GestureDetector(
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      const SearchScreen())),
                          child: const Text('See all',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF2D7A4F),
                                  fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 190,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: similar.length,
                      itemBuilder: (_, i) =>
                          _SimilarCard(product: similar[i]),
                    ),
                  ),
                ],

                const SizedBox(height: 110),
              ],
            ),
          ),
        ],
      ),

      // ── Bottom Action Bar ────────────────────────────────────────────
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.07),
                blurRadius: 12,
                offset: const Offset(0, -4))
          ],
        ),
        child: p.quantity == 0
            ? SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Out of Stock',
                      style: TextStyle(
                          fontSize: 15, color: Colors.grey)),
                ),
              )
            : Row(children: [
                // Make Offer
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _showOfferSheet,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFE8A020),
                        side: const BorderSide(
                            color: Color(0xFFE8A020), width: 1.5),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.local_offer_outlined,
                          size: 18),
                      label: const Text('Offer',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Add to Cart
                Expanded(
                  flex: 3,
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _addToCart,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2D7A4F),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.add_shopping_cart,
                          size: 18),
                      label: Text(
                        'Add to Cart · ₵${totalPrice.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ]),
      ),
    );
  }
}

// ── Helper Widgets ─────────────────────────────────────────────────────────────

class _ImagePlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFEAF3DE),
        child: const Center(
            child:
                Icon(Icons.eco, size: 80, color: Color(0xFF2D7A4F))),
      );
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color:
              enabled ? const Color(0xFFEAF3DE) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon,
            size: 18,
            color: enabled
                ? const Color(0xFF2D7A4F)
                : Colors.grey.shade300),
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ContactButton(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontSize: 14)),
            ]),
      ),
    );
  }
}

class _SimilarCard extends StatelessWidget {
  final ProductModel product;
  const _SimilarCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) =>
                ProductDetailScreen(product: product)),
      ),
      child: Container(
        width: 140,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12)),
              child: Container(
                height: 100,
                color: const Color(0xFFEAF3DE),
                child: product.imageUrl != null
                    ? Image.network(product.imageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity)
                    : const Center(
                        child: Icon(Icons.eco,
                            size: 36, color: Color(0xFF2D7A4F))),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(product.farmerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10, color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(
                    '₵${product.price.toStringAsFixed(0)}/${product.unit}',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D7A4F)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
