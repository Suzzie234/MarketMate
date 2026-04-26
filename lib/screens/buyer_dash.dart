import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../providers/product_provider.dart';
import '../widgets/offline_banner.dart';
import 'search_screen.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';


class BuyerDashboard extends StatefulWidget {
  const BuyerDashboard({super.key});

  @override
  State<BuyerDashboard> createState() => _BuyerDashboardState();
}

class _BuyerDashboardState extends State<BuyerDashboard> {
  int  _navIndex  = 0;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadAllProducts();
    });
  }

  Future<void> _checkConnectivity() async {
    final result = await Connectivity().checkConnectivity();
    setState(() => _isOffline = result == ConnectivityResult.none);
  }

  Widget _buildBody() {
    final auth     = context.watch<AuthProvider>();
    final products = context.watch<ProductProvider>();

    switch (_navIndex) {
      case 1:
        return const _ExploreTab();
      case 2:
        return const _OrdersTab();
      case 3:
        return _ProfileTab(
          name:  auth.currentUser?.name  ?? '',
          email: auth.currentUser?.email ?? '',
          phone: auth.currentUser?.phone ?? '',
          onSignOut: () async {
            await context.read<AuthProvider>().signOut();
            if (mounted) Navigator.pushReplacementNamed(context, '/login');
          },
        );
      default:
        return _HomeTab(isOffline: _isOffline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AuthProvider>();
    final products  = context.watch<ProductProvider>();
    final firstName = auth.currentUser?.name.split(' ').first ?? 'Buyer';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Column(
          children: [
            _BuyerHeader(
              name:      firstName,
              navIndex:  _navIndex,
              cartCount: products.cartCount,
            ),
            if (_isOffline) const OfflineBanner(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      bottomNavigationBar: _BottomNav(
        index:     _navIndex,
        cartCount: products.cartCount,
        onTap:     (i) => setState(() => _navIndex = i),
      ),
    );
  }
}

// Buyer Header

class _BuyerHeader extends StatelessWidget {
  final String name;
  final int    navIndex;
  final int    cartCount;

  const _BuyerHeader({
    required this.name,
    required this.navIndex,
    required this.cartCount,
  });

  String get _title {
    switch (navIndex) {
      case 1:  return 'Explore';
      case 2:  return 'My Orders';
      case 3:  return 'Profile';
      default: return 'MarketMate';
    }
  }

  String get _subtitle {
    switch (navIndex) {
      case 1:  return 'Discover fresh produce & trusted farmers';
      case 2:  return 'Track your orders';
      case 3:  return 'Your account';
      default: return 'Good day, $name! 👋';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color:   const Color(0xFF1B5E20),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (navIndex == 1)
                const Text('✦ ', style: TextStyle(color: Colors.white, fontSize: 16)),
              Expanded(
                child: Text(
                  _title,
                  style: const TextStyle(
                    color:      Colors.white,
                    fontSize:   22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // Cart icon (only on home)
              if (navIndex == 0) ...[
                Stack(children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_basket_outlined,
                        color: Colors.white),
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const CartScreen())),
                  ),
                  if (cartCount > 0)
                    Positioned(
                      right: 6, top: 6,
                      child: Container(
                        width: 16, height: 16,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE8A020),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text('$cartCount',
                              style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                        ),
                      ),
                    ),
                ]),
                CircleAvatar(
                  radius:          17,
                  backgroundColor: Colors.white24,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'B',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            _subtitle,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          // Search bar on Explore tab
          if (navIndex == 1) ...[
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SearchScreen())),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color:        Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  Icon(Icons.search, color: Colors.grey.shade400, size: 18),
                  const SizedBox(width: 8),
                  Text('Search products, farmers, markets...',
                      style: TextStyle(
                          color:    Colors.grey.shade400,
                          fontSize: 13)),
                ]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Home Tab ──────────────────────────────────────────────────────────────────

class _HomeTab extends StatelessWidget {
  final bool isOffline;
  const _HomeTab({required this.isOffline});

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();

    return RefreshIndicator(
      onRefresh: () => context.read<ProductProvider>().loadAllProducts(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search bar
            GestureDetector(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SearchScreen())),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color:        Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Row(children: [
                  Icon(Icons.search,
                      color: Colors.grey.shade400, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    isOffline
                        ? 'Search cached listings...'
                        : 'Search tomatoes, yam, corn...',
                    style: TextStyle(
                        color: Colors.grey.shade400, fontSize: 14),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 20),

            // Trending section
            _SectionHeader(
              title:    'Trending Now',
              icon:     Icons.trending_up_rounded,
              onSeeAll: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SearchScreen())),
            ),
            const SizedBox(height: 10),
            if (products.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (products.allProducts.isEmpty)
              _EmptyState(isOffline: isOffline)
            else
              _TrendingScroll(products: products.allProducts.take(6).toList()),

            const SizedBox(height: 20),

            // All listings
            _SectionHeader(
              title:    'All Listings',
              onSeeAll: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SearchScreen())),
            ),
            const SizedBox(height: 10),
            if (!products.isLoading && products.allProducts.isNotEmpty)
              _ProductGrid(products: products.allProducts),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ── Explore Tab ───────────────────────────────────────────────────────────────

class _ExploreTab extends StatelessWidget {
  const _ExploreTab();

  static const _cats = [
    {'name': 'Vegetables', 'emoji': '🥬', 'color': Color(0xFFE8F5E9)},
    {'name': 'Fruits',     'emoji': '🍎', 'color': Color(0xFFFCE4EC)},
    {'name': 'Grains',     'emoji': '🌾', 'color': Color(0xFFFFF8E1)},
    {'name': 'Tubers',     'emoji': '🥔', 'color': Color(0xFFE8F5E9)},
    {'name': 'Legumes',    'emoji': '🫘', 'color': Color(0xFFEDE7F6)},
    {'name': 'Spices',     'emoji': '🌶️', 'color': Color(0xFFFFEBEE)},
  ];

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();

    return RefreshIndicator(
      onRefresh: () => context.read<ProductProvider>().loadAllProducts(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Browse by Category
            const Text(
              'Browse by Category',
              style: TextStyle(
                  fontSize:   16,
                  fontWeight: FontWeight.bold,
                  color:      Color(0xFF1B1B1B)),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics:    const NeverScrollableScrollPhysics(),
              itemCount:  _cats.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount:   3,
                crossAxisSpacing: 10,
                mainAxisSpacing:  10,
                childAspectRatio: 1.0,
              ),
              itemBuilder: (_, i) {
                final cat   = _cats[i];
                final count = products.allProducts
                    .where((p) =>
                        p.category.toLowerCase() ==
                        (cat['name'] as String).toLowerCase())
                    .length;
                return _CategoryCard(
                  emoji: cat['emoji'] as String,
                  name:  cat['name']  as String,
                  count: count,
                  color: cat['color'] as Color,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SearchScreen()),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // Trending Now
            _SectionHeader(
              title:    'Trending Now',
              icon:     Icons.trending_up_rounded,
              onSeeAll: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SearchScreen())),
            ),
            const SizedBox(height: 10),
            if (products.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (products.allProducts.isEmpty)
              const _EmptyState(isOffline: false)
            else
              _TrendingScroll(
                  products: products.allProducts.take(6).toList()),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ── Orders Tab ────────────────────────────────────────────────────────────────

class _OrdersTab extends StatelessWidget {
  const _OrdersTab();

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<ProductProvider>().recentOrders;

    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text('No orders yet',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Text('Your orders will appear here',
                style: TextStyle(
                    fontSize: 13, color: Colors.grey.shade500)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding:     const EdgeInsets.all(16),
      itemCount:   orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _OrderCard(order: orders[i]),
    );
  }
}

// ── Order Card ────────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  final order;
  const _OrderCard({required this.order});

  Color _statusColor(String status) {
    switch (status) {
      case 'confirmed':  return Colors.blue;
      case 'completed':  return const Color(0xFF2E7D32);
      case 'cancelled':  return Colors.red;
      default:           return const Color(0xFFE8A020);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:    const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            color:        const Color(0xFFEAF3DE),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.eco,
              color: Color(0xFF2E7D32), size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(order.productName,
                  style: const TextStyle(
                      fontSize:   14,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text('${order.quantity} ${order.unit} · ₵${order.totalPrice.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF757575))),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color:        _statusColor(order.status).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            order.status[0].toUpperCase() + order.status.substring(1),
            style: TextStyle(
                fontSize:   11,
                fontWeight: FontWeight.bold,
                color:      _statusColor(order.status)),
          ),
        ),
      ]),
    );
  }
}

// ── Category Card ─────────────────────────────────────────────────────────────

class _CategoryCard extends StatelessWidget {
  final String   emoji, name;
  final int      count;
  final Color    color;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.emoji,
    required this.name,
    required this.count,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width:  44, height: 44,
              decoration: BoxDecoration(
                color:        color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(emoji,
                    style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(height: 8),
            Text(name,
                style: const TextStyle(
                    fontSize:   12,
                    fontWeight: FontWeight.bold,
                    color:      Color(0xFF1B1B1B))),
            const SizedBox(height: 2),
            Text('$count items',
                style: const TextStyle(
                    fontSize: 10, color: Color(0xFF757575))),
          ],
        ),
      ),
    );
  }
}

// ── Trending Scroll ───────────────────────────────────────────────────────────

class _TrendingScroll extends StatelessWidget {
  final List<ProductModel> products;
  const _TrendingScroll({required this.products});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount:       products.length,
        itemBuilder:     (_, i) => _TrendingCard(
          product: products[i],
          badge:   '+${(15 + i * 10)}%',
        ),
      ),
    );
  }
}

class _TrendingCard extends StatelessWidget {
  final ProductModel product;
  final String       badge;

  const _TrendingCard({required this.product, required this.badge});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ProductDetailScreen(product: product)),
      ),
      child: Container(
        width:  150,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14)),
              child: Stack(children: [
                Container(
                  height: 110, width: double.infinity,
                  color:  const Color(0xFFEAF3DE),
                  child:  product.imageUrl != null
                      ? Image.network(product.imageUrl!,
                          fit: BoxFit.cover)
                      : const Center(
                          child: Icon(Icons.eco,
                              size:  36,
                              color: Color(0xFF4CAF50))),
                ),
                // Trending badge
                Positioned(
                  top: 8, left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color:        const Color(0xFF2E7D32),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(children: [
                      const Icon(Icons.trending_up,
                          color: Colors.white, size: 11),
                      const SizedBox(width: 3),
                      Text(badge,
                          style: const TextStyle(
                              color:      Colors.white,
                              fontSize:   10,
                              fontWeight: FontWeight.bold)),
                    ]),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize:   12,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(
                    '₵${product.price.toStringAsFixed(0)}/${product.unit}',
                    style: const TextStyle(
                        fontSize:   12,
                        fontWeight: FontWeight.bold,
                        color:      Color(0xFF2E7D32)),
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

// ── Product Grid ──────────────────────────────────────────────────────────────

class _ProductGrid extends StatelessWidget {
  final List<ProductModel> products;
  const _ProductGrid({required this.products});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics:    const NeverScrollableScrollPhysics(),
      itemCount:  products.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount:   2,
        crossAxisSpacing: 12,
        mainAxisSpacing:  12,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (_, i) => BuyerProductCard(product: products[i]),
    );
  }
}

// ── Buyer Product Card ────────────────────────────────────────────────────────

class BuyerProductCard extends StatelessWidget {
  final ProductModel product;
  const BuyerProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ProductDetailScreen(product: product)),
      ),
      child: Container(
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(14)),
              child: Stack(children: [
                Container(
                  height: 110,
                  width:  double.infinity,
                  color:  const Color(0xFFEAF3DE),
                  child:  product.imageUrl != null
                      ? Image.network(product.imageUrl!,
                          fit: BoxFit.cover, width: double.infinity,
                          height: 110)
                      : const Center(
                          child: Icon(Icons.eco,
                              size: 40, color: Color(0xFF4CAF50))),
                ),
                // Quick add button
                Positioned(
                  bottom: 8, right: 8,
                  child: GestureDetector(
                    onTap: () {
                      context.read<ProductProvider>().addToCart(product);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('${product.name} added to cart'),
                        backgroundColor: const Color(0xFF2E7D32),
                        duration: const Duration(seconds: 1),
                      ));
                    },
                    child: Container(
                      width:  30, height: 30,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2E7D32),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add,
                          color: Colors.white, size: 18),
                    ),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize:   13,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Row(children: [
                    const Icon(Icons.location_on_outlined,
                        size: 11, color: Colors.grey),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(product.locationName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 10, color: Colors.grey)),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('₵${product.price.toStringAsFixed(0)}',
                          style: const TextStyle(
                              fontSize:   14,
                              fontWeight: FontWeight.bold,
                              color:      Color(0xFF2E7D32))),
                      Text('/${product.unit}',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.grey)),
                    ],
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

// ── Profile Tab ───────────────────────────────────────────────────────────────

class _ProfileTab extends StatelessWidget {
  final String name, email, phone;
  final VoidCallback onSignOut;

  const _ProfileTab({
    required this.name,
    required this.email,
    required this.phone,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SizedBox(height: 8),
          // Avatar
          CircleAvatar(
            radius:          44,
            backgroundColor: Colors.white,
            child: Text(initials,
                style: const TextStyle(
                    fontSize:   28,
                    fontWeight: FontWeight.bold,
                    color:      Color(0xFF1B5E20))),
          ),
          const SizedBox(height: 12),
          Text(name,
              style: const TextStyle(
                  fontSize:   20,
                  fontWeight: FontWeight.bold,
                  color:      Color(0xFF1B1B1B))),
          const SizedBox(height: 4),
          const Text('Buyer',
              style: TextStyle(
                  color: Color(0xFF757575), fontSize: 13)),
          const SizedBox(height: 24),

          // Contact info
          _ContactCard(email: email, phone: phone),
          const SizedBox(height: 12),

          // Menu
          _MenuItem(
              icon:  Icons.edit_outlined,
              label: 'Edit Profile',
              onTap: () {}),
          _MenuItem(
              icon:  Icons.receipt_long_outlined,
              label: 'My Orders',
              onTap: () {}),
          _MenuItem(
              icon:  Icons.notifications_outlined,
              label: 'Notifications',
              onTap: () {}),
          _MenuItem(
              icon:  Icons.help_outline_rounded,
              label: 'Help & Support',
              onTap: () {}),
          const SizedBox(height: 8),
          _MenuItem(
              icon:  Icons.logout_rounded,
              label: 'Sign Out',
              color: Colors.red,
              onTap: onSignOut),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final String email, phone;
  const _ContactCard({required this.email, required this.phone});

  @override
  Widget build(BuildContext context) {
    return Container(
      width:   double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Contact Information',
              style: TextStyle(
                  fontSize:   14,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.phone_outlined,
                size: 16, color: Color(0xFF2E7D32)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              const Text('Phone',
                  style: TextStyle(
                      fontSize: 11, color: Color(0xFF757575))),
              Text(phone.isEmpty ? 'Not set' : phone,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500)),
            ]),
          ]),
          const Divider(height: 16),
          Row(children: [
            const Icon(Icons.mail_outline_rounded,
                size: 16, color: Color(0xFF2E7D32)),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              const Text('Email',
                  style: TextStyle(
                      fontSize: 11, color: Color(0xFF757575))),
              Text(email,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500)),
            ]),
          ]),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String   label;
  final Color?   color;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? const Color(0xFF1B1B1B);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin:   const EdgeInsets.only(bottom: 8),
        padding:  const EdgeInsets.symmetric(
            horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color:        Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFEEEEEE)),
        ),
        child: Row(children: [
          Icon(icon, size: 18, color: c),
          const SizedBox(width: 12),
          Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize:   14,
                      fontWeight: FontWeight.w500,
                      color:      c))),
          Icon(Icons.chevron_right_rounded,
              size: 18, color: Colors.grey.shade400),
        ]),
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String    title;
  final IconData? icon;
  final VoidCallback onSeeAll;

  const _SectionHeader({
    required this.title,
    required this.onSeeAll,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: const Color(0xFF2E7D32)),
            const SizedBox(width: 6),
          ],
          Text(title,
              style: const TextStyle(
                  fontSize:   16,
                  fontWeight: FontWeight.bold,
                  color:      Color(0xFF1B1B1B))),
        ]),
        GestureDetector(
          onTap: onSeeAll,
          child: Row(children: const [
            Text('View all',
                style: TextStyle(
                    fontSize:   12,
                    color:      Color(0xFF2E7D32),
                    fontWeight: FontWeight.w500)),
            SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded,
                size: 14, color: Color(0xFF2E7D32)),
          ]),
        ),
      ],
    );
  }
}

// ── Empty State ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final bool isOffline;
  const _EmptyState({required this.isOffline});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(children: [
          Icon(
            isOffline
                ? Icons.wifi_off_outlined
                : Icons.search_off_outlined,
            size:  56,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          Text(
            isOffline ? 'You\'re offline' : 'No products yet',
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          Text(
            isOffline
                ? 'Check your connection'
                : 'Check back soon for fresh listings',
            style: TextStyle(
                fontSize: 13, color: Colors.grey.shade500),
          ),
        ]),
      ),
    );
  }
}

// ── Bottom Nav ────────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final int   index;
  final int   cartCount;
  final ValueChanged<int> onTap;

  const _BottomNav({
    required this.index,
    required this.cartCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex:         index,
      onTap:                onTap,
      selectedItemColor:    const Color(0xFF2E7D32),
      unselectedItemColor:  Colors.grey,
      type:                 BottomNavigationBarType.fixed,
      backgroundColor:      Colors.white,
      elevation:            8,
      selectedLabelStyle:   const TextStyle(
          fontSize: 11, fontWeight: FontWeight.w600),
      unselectedLabelStyle: const TextStyle(fontSize: 11),
      items: [
        const BottomNavigationBarItem(
            icon:       Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label:      'Home'),
        const BottomNavigationBarItem(
            icon:       Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore_rounded),
            label:      'Explore'),
        BottomNavigationBarItem(
          icon: Badge(
            isLabelVisible: cartCount > 0,
            label:          Text('$cartCount'),
            child: const Icon(Icons.receipt_long_outlined),
          ),
          activeIcon: Badge(
            isLabelVisible: cartCount > 0,
            label:          Text('$cartCount'),
            child: const Icon(Icons.receipt_long_rounded),
          ),
          label: 'Orders',
        ),
        const BottomNavigationBarItem(
            icon:       Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label:      'Profile'),
      ],
    );
  }
}