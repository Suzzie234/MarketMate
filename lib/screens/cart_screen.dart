import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../models/product_model.dart';
import '../providers/product_provider.dart';
import '../providers/auth_provider.dart';
import 'product_detail_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  // Track quantities per product id
  final Map<String, int> _quantities = {};

  int _qtyFor(String id) => _quantities[id] ?? 1;

  void _increment(String id) =>
      setState(() => _quantities[id] = _qtyFor(id) + 1);

  void _decrement(String id) {
    if (_qtyFor(id) <= 1) {
      _confirmRemove(id);
    } else {
      setState(() => _quantities[id] = _qtyFor(id) - 1);
    }
  }

  void _confirmRemove(String productId) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Remove item?'),
        content: const Text('This item will be removed from your cart.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context.read<ProductProvider>().removeFromCart(productId);
              _quantities.remove(productId);
              Navigator.pop(context);
            },
            child: const Text('Remove',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  double _totalPrice(List<ProductModel> cart) {
    return cart.fold(
        0, (sum, p) => sum + (p.price * _qtyFor(p.id)));
  }

  Future<void> _placeOrder(BuildContext context, ProductModel product) async {
    final auth = context.read<AuthProvider>();
    final provider = context.read<ProductProvider>();
    final qty = _qtyFor(product.id);
    final total = product.price * qty;

    // Show order confirmation bottom sheet
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _OrderConfirmSheet(
        product: product,
        quantity: qty,
        total: total,
        buyerName: auth.currentUser?.name ?? '',
        buyerPhone: auth.currentUser?.phone ?? '',
        onConfirm: (pickupLocation, notes) async {
          try {
            await provider.placeOrder(
              product: product,
              quantity: qty,
              buyerName: auth.currentUser?.name ?? '',
              buyerPhone: auth.currentUser?.phone ?? '',
              pickupLocation: pickupLocation,
              notes: notes,
            );
            provider.removeFromCart(product.id);
            _quantities.remove(product.id);
            if (context.mounted) {
              Navigator.pop(context); // close sheet
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Order placed successfully!'),
                  backgroundColor: Color(0xFF2D7A4F),
                ),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed: $e')),
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<ProductProvider>().cart;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A5C38),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          'My cart (${cart.length})',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (cart.isNotEmpty)
            TextButton(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  title: const Text('Clear cart?'),
                  content:
                      const Text('All items will be removed from your cart.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel')),
                    TextButton(
                      onPressed: () {
                        context.read<ProductProvider>().clearCart();
                        _quantities.clear();
                        Navigator.pop(context);
                      },
                      child: const Text('Clear all',
                          style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ),
              child: const Text('Clear all',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
            ),
        ],
      ),
      body: cart.isEmpty
          ? _EmptyCart()
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    itemCount: cart.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _CartItemCard(
                      product: cart[i],
                      quantity: _qtyFor(cart[i].id),
                      onIncrement: () => _increment(cart[i].id),
                      onDecrement: () => _decrement(cart[i].id),
                      onRemove: () => _confirmRemove(cart[i].id),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ProductDetailScreen(product: cart[i]),
                        ),
                      ),
                      onOrder: () => _placeOrder(context, cart[i]),
                    ),
                  ),
                ),

                // ── Order summary footer ──────────────────────────────────
                _OrderSummary(
                  cart: cart,
                  quantities: _quantities,
                  total: _totalPrice(cart),
                  onCheckout: () async {
                    for (final p in List.from(cart)) {
                      await _placeOrder(context, p);
                    }
                  },
                ),
              ],
            ),
    );
  }
}

// Cart Item Card

class _CartItemCard extends StatelessWidget {
  final ProductModel product;
  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;
  final VoidCallback onTap;
  final VoidCallback onOrder;

  const _CartItemCard({
    required this.product,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    required this.onTap,
    required this.onOrder,
  });

  @override
  Widget build(BuildContext context) {
    final lineTotal = product.price * quantity;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  // Product image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 72,
                      height: 72,
                      color: const Color(0xFFEAF3DE),
                      child: product.imageUrl != null
                          ? Image.network(product.imageUrl!, fit: BoxFit.cover)
                          : const Center(
                              child: Icon(Icons.eco,
                                  size: 30, color: Color(0xFF2D7A4F))),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(product.name,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close,
                                  size: 16, color: Colors.grey),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: onRemove,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(children: [
                          const Icon(Icons.location_on_outlined,
                              size: 11, color: Colors.grey),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(product.locationName,
                                style: const TextStyle(
                                    fontSize: 11, color: Colors.grey),
                                overflow: TextOverflow.ellipsis),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Unit price
                            Text(
                              '₵${product.price.toStringAsFixed(0)}/${product.unit}',
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2D7A4F)),
                            ),
                            // Quantity stepper
                            Row(children: [
                              _StepperBtn(
                                icon: Icons.remove,
                                onTap: onDecrement,
                              ),
                              Container(
                                width: 32,
                                alignment: Alignment.center,
                                child: Text('$quantity',
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold)),
                              ),
                              _StepperBtn(
                                icon: Icons.add,
                                onTap: onIncrement,
                                isPrimary: true,
                              ),
                            ]),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Line total + order button
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(14)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Subtotal',
                          style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Text(
                        '₵${lineTotal.toStringAsFixed(0)}',
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A5C38)),
                      ),
                    ],
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2D7A4F),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onOrder,
                    child: const Text('Order now',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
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

// Quantity Stepper Button

class _StepperBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;
  const _StepperBtn(
      {required this.icon, required this.onTap, this.isPrimary = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: isPrimary ? const Color(0xFF2D7A4F) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isPrimary ? const Color(0xFF2D7A4F) : Colors.grey.shade300,
          ),
        ),
        child: Icon(icon,
            size: 16,
            color: isPrimary ? Colors.white : Colors.grey.shade600),
      ),
    );
  }
}

// ── Order Summary Footer 

class _OrderSummary extends StatelessWidget {
  final List<ProductModel> cart;
  final Map<String, int> quantities;
  final double total;
  final VoidCallback onCheckout;

  const _OrderSummary({
    required this.cart,
    required this.quantities,
    required this.total,
    required this.onCheckout,
  });

  int _qtyFor(String id) => quantities[id] ?? 1;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          // Item breakdown
          ...cart.map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${p.name} × ${_qtyFor(p.id)}',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey)),
                    Text(
                      '₵${(p.price * _qtyFor(p.id)).toStringAsFixed(0)}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              )),

          const Divider(height: 16),

          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
              Text(
                '₵${total.toStringAsFixed(0)}',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A5C38)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Checkout button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D7A4F),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onCheckout,
              child: Text(
                'Place all orders (${cart.length})',
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Order Confirm Bottom Sheet 
class _OrderConfirmSheet extends StatefulWidget {
  final ProductModel product;
  final int quantity;
  final double total;
  final String buyerName;
  final String buyerPhone;
  final Function(String pickupLocation, String notes) onConfirm;

  const _OrderConfirmSheet({
    required this.product,
    required this.quantity,
    required this.total,
    required this.buyerName,
    required this.buyerPhone,
    required this.onConfirm,
  });

  @override
  State<_OrderConfirmSheet> createState() => _OrderConfirmSheetState();
}

class _OrderConfirmSheetState extends State<_OrderConfirmSheet> {
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          const Text('Confirm order',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),

          // Product summary
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF3DE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.product.name,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold)),
                    Text(
                      '${widget.quantity} ${widget.product.unit} × ₵${widget.product.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                Text('₵${widget.total.toStringAsFixed(0)}',
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D7A4F))),
              ],
            ),
          ),

          // Pickup location
          const Text('Pickup location',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          TextField(
            controller: _locationCtrl,
            decoration: InputDecoration(
              hintText: 'e.g. Accra Central Market, Gate 3',
              hintStyle:
                  TextStyle(color: Colors.grey.shade400, fontSize: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              prefixIcon: const Icon(Icons.location_on_outlined,
                  color: Color(0xFF2D7A4F), size: 18),
            ),
          ),
          const SizedBox(height: 12),

          // Notes
          const Text('Notes (optional)',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          TextField(
            controller: _notesCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Any special requests for the farmer?',
              hintStyle:
                  TextStyle(color: Colors.grey.shade400, fontSize: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 16),

          // Confirm button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D7A4F),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _loading
                  ? null
                  : () async {
                      setState(() => _loading = true);
                      await widget.onConfirm(
                        _locationCtrl.text.trim(),
                        _notesCtrl.text.trim(),
                      );
                      setState(() => _loading = false);
                    },
              child: _loading
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Confirm & place order',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

// Empty Cart

class _EmptyCart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_basket_outlined,
              size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('Your cart is empty',
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade500)),
          const SizedBox(height: 6),
          Text('Add produce from the marketplace',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade400)),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D7A4F),
              padding: const EdgeInsets.symmetric(
                  horizontal: 28, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Browse listings',
                style: TextStyle(color: Colors.white, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}