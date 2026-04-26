import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/product_model.dart';
import '../models/order_model.dart';
import '../providers/product_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/offline_banner.dart';
import 'add_product_screen.dart';
import 'farmer_orders_screen.dart';

class FarmerDashboard extends StatefulWidget {
  const FarmerDashboard({super.key});

  @override
  State<FarmerDashboard> createState() => _FarmerDashboardState();
}

class _FarmerDashboardState extends State<FarmerDashboard> {
  int _navIndex = 0;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadFarmerProducts();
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
        return _ListingsTab(
          products: products.farmerProducts,
          isLoading: products.isLoading,
        );
      case 2:
        return const FarmerOrdersScreen(embedded: true);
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
    final firstName = auth.currentUser?.name.split(' ').first ?? 'Farmer';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Column(
          children: [
            _DashHeader(
              name:        firstName,
              products:    products.farmerProducts,
              navIndex:    _navIndex,
            ),
            if (_isOffline) const OfflineBanner(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      bottomNavigationBar: _BottomNav(
        index:  _navIndex,
        onTap:  (i) => setState(() => _navIndex = i),
      ),
      floatingActionButton: (_navIndex == 0 || _navIndex == 1)
          ? FloatingActionButton(
              backgroundColor: const Color(0xFF2E7D32),
              shape: const CircleBorder(),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AddProductScreen()),
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 28),
            )
          : null,
    );
  }
}

// ── Dashboard Header (stats) ──────────────────────────────────────────────────

class _DashHeader extends StatelessWidget {
  final String name;
  final List<ProductModel> products;
  final int navIndex;

  const _DashHeader({
    required this.name,
    required this.products,
    required this.navIndex,
  });

  String get _headerTitle {
    switch (navIndex) {
      case 1: return 'My Listings';
      case 2: return 'My Orders';
      case 3: return 'Profile';
      default: return 'My Dashboard';
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalSales = context
        .watch<ProductProvider>()
        .recentOrders
        .where((o) => o.status == 'completed')
        .fold<double>(0, (sum, o) => sum + o.totalPrice);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF1B5E20),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            _headerTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (navIndex == 0) ...[
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  'Welcome back, $name!',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 4),
                const Text('🌾', style: TextStyle(fontSize: 13)),
              ],
            ),
            const SizedBox(height: 16),

            // Stat boxes
            Row(
              children: [
                _StatBox(
                  icon: Icons.inventory_2_outlined,
                  value: '${products.length}',
                  label: 'Products',
                ),
                const SizedBox(width: 10),
                _StatBox(
                  icon: Icons.shopping_cart_outlined,
                  value: context
                      .watch<ProductProvider>()
                      .recentOrders
                      .length
                      .toString(),
                  label: 'Orders',
                ),
                const SizedBox(width: 10),
                _StatBox(
                  icon: Icons.trending_up_rounded,
                  value: '₵${totalSales.toStringAsFixed(0)}',
                  label: 'Sales',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatBox({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
          ],
        ),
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
      onRefresh: () async {
        await context.read<ProductProvider>().loadFarmerProducts();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Listings',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1B1B1B),
              ),
            ),
            const SizedBox(height: 12),
            if (products.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (products.farmerProducts.isEmpty)
              _EmptyListings()
            else
              _ProductGrid(products: products.farmerProducts),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

// ── Listings Tab ──────────────────────────────────────────────────────────────

class _ListingsTab extends StatelessWidget {
  final List<ProductModel> products;
  final bool isLoading;
  const _ListingsTab({required this.products, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () =>
          context.read<ProductProvider>().loadFarmerProducts(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isLoading)
              const Center(child: CircularProgressIndicator())
            else if (products.isEmpty)
              _EmptyListings()
            else
              _ProductGrid(products: products),
            const SizedBox(height: 80),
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
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount:   2,
        crossAxisSpacing: 12,
        mainAxisSpacing:  12,
        childAspectRatio: 0.75,
      ),
      itemBuilder: (_, i) => _FarmerProductCard(product: products[i]),
    );
  }
}

// ── Farmer Product Card ───────────────────────────────────────────────────────

class _FarmerProductCard extends StatelessWidget {
  final ProductModel product;
  const _FarmerProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final isActive = product.isAvailable && product.quantity > 0;
    final isSold   = product.quantity == 0;

    return Container(
      decoration: BoxDecoration(
        color:        Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image + badge
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14)),
            child: Stack(
              children: [
                Container(
                  height:     110,
                  width:      double.infinity,
                  color:      const Color(0xFFEAF3DE),
                  child: product.imageUrl != null
                      ? Image.network(product.imageUrl!,
                          fit: BoxFit.cover)
                      : const Center(
                          child: Icon(Icons.eco,
                              size: 36, color: Color(0xFF4CAF50))),
                ),
                // Status badge
                Positioned(
                  top:   8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isSold
                          ? Colors.grey
                          : const Color(0xFF2E7D32),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isSold ? 'Sold' : 'Active',
                      style: const TextStyle(
                        color:      Colors.white,
                        fontSize:   10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Details
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines:  2,
                  overflow:  TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize:   13,
                    fontWeight: FontWeight.bold,
                    color:      Color(0xFF1B1B1B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${product.quantity} ${product.unit}',
                  style: const TextStyle(
                    fontSize: 11,
                    color:    Color(0xFF757575),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₵${product.price.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize:   14,
                        fontWeight: FontWeight.bold,
                        color:      Color(0xFF2E7D32),
                      ),
                    ),
                    // Edit & delete
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {},
                          child: const Icon(
                            Icons.edit_outlined,
                            size:  18,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () =>
                              _confirmDelete(context, product),
                          child: const Icon(
                            Icons.delete_outline_rounded,
                            size:  18,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, ProductModel product) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete listing?'),
        content: Text(
            'Are you sure you want to delete "${product.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context
                  .read<ProductProvider>()
                  .deleteProduct(product.id);
              Navigator.pop(context);
            },
            child: const Text('Delete',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// ── Empty Listings ────────────────────────────────────────────────────────────

class _EmptyListings extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          children: [
            Icon(Icons.inventory_2_outlined,
                size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            const Text(
              'No listings yet',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap the + button to add your first product',
              style: TextStyle(
                  fontSize: 13, color: Colors.grey.shade500),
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
            child: Text(
              initials,
              style: const TextStyle(
                fontSize:   28,
                fontWeight: FontWeight.bold,
                color:      Color(0xFF1B5E20),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(name,
              style: const TextStyle(
                  fontSize:   20,
                  fontWeight: FontWeight.bold,
                  color:      Colors.white)),
          const SizedBox(height: 4),
          const Text('Farmer',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 24),

          // Stats row
          Container(
            padding:      const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color:        Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ProfileStat(
                    icon:  Icons.shopping_cart_outlined,
                    value: context
                        .read<ProductProvider>()
                        .recentOrders
                        .length
                        .toString(),
                    label: 'Orders'),
                _ProfileStat(
                    icon:  Icons.inventory_2_outlined,
                    value: context
                        .read<ProductProvider>()
                        .farmerProducts
                        .length
                        .toString(),
                    label: 'Products'),
                const _ProfileStat(
                    icon:  Icons.star_outline_rounded,
                    value: '4.8',
                    label: 'Reviews'),
                const _ProfileStat(
                    icon:  Icons.workspace_premium_outlined,
                    value: '3',
                    label: 'Badges'),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Contact info card
          _InfoCard(email: email, phone: phone),
          const SizedBox(height: 12),

          // Menu items
          _MenuItem(
              icon: Icons.edit_outlined,
              label: 'Edit Profile',
              onTap: () {}),
          _MenuItem(
              icon: Icons.location_on_outlined,
              label: 'My Addresses',
              onTap: () {}),
          _MenuItem(
              icon: Icons.notifications_outlined,
              label: 'Notifications',
              onTap: () {}),
          _MenuItem(
              icon: Icons.help_outline_rounded,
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

class _ProfileStat extends StatelessWidget {
  final IconData icon;
  final String value, label;
  const _ProfileStat(
      {required this.icon,
      required this.value,
      required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Icon(icon, color: const Color(0xFF2E7D32), size: 22),
      const SizedBox(height: 4),
      Text(value,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold)),
      Text(label,
          style: const TextStyle(
              fontSize: 11, color: Color(0xFF757575))),
    ]);
  }
}

class _InfoCard extends StatelessWidget {
  final String email, phone;
  const _InfoCard({required this.email, required this.phone});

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
                      fontSize: 13,
                      fontWeight: FontWeight.w500)),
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
                      fontSize: 13,
                      fontWeight: FontWeight.w500)),
            ]),
          ]),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;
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

// ── Bottom Nav 
class _BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex:      index,
      onTap:             onTap,
      selectedItemColor: const Color(0xFF2E7D32),
      unselectedItemColor: Colors.grey,
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      elevation: 8,
      selectedLabelStyle:
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      unselectedLabelStyle: const TextStyle(fontSize: 11),
      items: const [
        BottomNavigationBarItem(
            icon:       Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label:      'Home'),
        BottomNavigationBarItem(
            icon:       Icon(Icons.grid_view_outlined),
            activeIcon: Icon(Icons.grid_view_rounded),
            label:      'Listings'),
        BottomNavigationBarItem(
            icon:       Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long_rounded),
            label:      'Orders'),
        BottomNavigationBarItem(
            icon:       Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label:      'Profile'),
      ],
    );
  }
}