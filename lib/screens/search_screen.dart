import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import 'product_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';
  String _sortBy = 'newest';
  double _maxPrice = 500;

  final List<String> _categories = [
    'All', 'Vegetables', 'Fruits', 'Grains',
    'Tubers', 'Legumes', 'Spices',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<ProductModel> _applyFilters(List<ProductModel> all) {
    var results = all.where((p) {
      final matchQuery = _query.isEmpty ||
          p.name.toLowerCase().contains(_query.toLowerCase()) ||
          p.locationName.toLowerCase().contains(_query.toLowerCase()) ||
          p.category.toLowerCase().contains(_query.toLowerCase());

      final matchCategory = _selectedCategory == 'All' ||
          p.category.toLowerCase() == _selectedCategory.toLowerCase();

      final matchPrice = p.price <= _maxPrice;

      return matchQuery && matchCategory && matchPrice;
    }).toList();

    switch (_sortBy) {
      case 'price_low':
        results.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_high':
        results.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'newest':
      default:
        results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return results;
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FilterSheet(
        selectedCategory: _selectedCategory,
        categories: _categories,
        maxPrice: _maxPrice,
        sortBy: _sortBy,
        onApply: (category, maxPrice, sortBy) {
          setState(() {
            _selectedCategory = category;
            _maxPrice = maxPrice;
            _sortBy = sortBy;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>().allProducts;
    final results = _applyFilters(products);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A5C38),
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Container(
          height: 40,
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: _controller,
            autofocus: true,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search produce, location...',
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              border: InputBorder.none,
              prefixIcon: Icon(Icons.search, color: Colors.grey.shade400, size: 20),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear, color: Colors.grey.shade400, size: 18),
                      onPressed: () {
                        _controller.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_outlined),
            onPressed: _showFilterSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          // Active filters bar
          if (_selectedCategory != 'All' || _maxPrice < 500 || _sortBy != 'newest')
            _ActiveFiltersBar(
              category: _selectedCategory,
              maxPrice: _maxPrice,
              sortBy: _sortBy,
              onClear: () => setState(() {
                _selectedCategory = 'All';
                _maxPrice = 500;
                _sortBy = 'newest';
              }),
            ),

          // Results count
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Text(
                  _query.isEmpty
                      ? '${results.length} listings'
                      : '${results.length} results for "$_query"',
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _showFilterSheet,
                  child: Row(children: [
                    const Icon(Icons.sort, size: 15, color: Color(0xFF2D7A4F)),
                    const SizedBox(width: 4),
                    Text(
                      _sortBy == 'price_low'
                          ? 'Price: Low'
                          : _sortBy == 'price_high'
                              ? 'Price: High'
                              : 'Newest',
                      style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF2D7A4F),
                          fontWeight: FontWeight.w500),
                    ),
                  ]),
                ),
              ],
            ),
          ),

          // Category chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: _categories.map((cat) {
                final sel = cat == _selectedCategory;
                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = cat),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: sel ? const Color(0xFF2D7A4F) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: sel
                            ? const Color(0xFF2D7A4F)
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Text(cat,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: sel ? Colors.white : Colors.grey.shade600)),
                  ),
                );
              }).toList(),
            ),
          ),

          // Results
          Expanded(
            child: results.isEmpty
                ? _EmptySearch(query: _query)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _SearchResultCard(
                      product: results[i],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Search Result Card ────────────────────────────────────────────────────────

class _SearchResultCard extends StatelessWidget {
  final ProductModel product;
  const _SearchResultCard({required this.product});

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
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          children: [
            // Image
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12),
              ),
              child: Container(
                width: 90,
                height: 90,
                color: const Color(0xFFEAF3DE),
                child: product.imageUrl != null
                    ? Image.network(product.imageUrl!, fit: BoxFit.cover)
                    : const Center(
                        child: Icon(Icons.eco,
                            size: 36, color: Color(0xFF2D7A4F))),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(product.name,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis),
                        ),
                        // Category badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF3DE),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(product.category,
                              style: const TextStyle(
                                  fontSize: 9,
                                  color: Color(0xFF2D7A4F),
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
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
                    const SizedBox(height: 2),
                    Text('${product.quantity} ${product.unit} available',
                        style: const TextStyle(
                            fontSize: 11, color: Colors.grey)),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '₵${product.price.toStringAsFixed(0)} / ${product.unit}',
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2D7A4F)),
                        ),
                        GestureDetector(
                          onTap: () {
                            context.read<ProductProvider>().addToCart(product);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${product.name} added to cart'),
                                duration: const Duration(seconds: 1),
                                backgroundColor: const Color(0xFF2D7A4F),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2D7A4F),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('Add to cart',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Filter Bottom Sheet ───────────────────────────────────────────────────────

class _FilterSheet extends StatefulWidget {
  final String selectedCategory;
  final List<String> categories;
  final double maxPrice;
  final String sortBy;
  final Function(String, double, String) onApply;

  const _FilterSheet({
    required this.selectedCategory,
    required this.categories,
    required this.maxPrice,
    required this.sortBy,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _category;
  late double _maxPrice;
  late String _sortBy;

  @override
  void initState() {
    super.initState();
    _category = widget.selectedCategory;
    _maxPrice = widget.maxPrice;
    _sortBy = widget.sortBy;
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

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Filters',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              TextButton(
                onPressed: () => setState(() {
                  _category = 'All';
                  _maxPrice = 500;
                  _sortBy = 'newest';
                }),
                child: const Text('Reset',
                    style: TextStyle(color: Color(0xFF2D7A4F))),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Category
          const Text('Category',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.categories.map((cat) {
              final sel = cat == _category;
              return GestureDetector(
                onTap: () => setState(() => _category = cat),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: sel ? const Color(0xFF2D7A4F) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: sel
                          ? const Color(0xFF2D7A4F)
                          : Colors.grey.shade300,
                    ),
                  ),
                  child: Text(cat,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: sel ? Colors.white : Colors.grey.shade700)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // Max price slider
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Max price',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              Text('₵${_maxPrice.toInt()}',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D7A4F))),
            ],
          ),
          Slider(
            value: _maxPrice,
            min: 1,
            max: 500,
            divisions: 50,
            activeColor: const Color(0xFF2D7A4F),
            onChanged: (v) => setState(() => _maxPrice = v),
          ),
          const SizedBox(height: 8),

          // Sort by
          const Text('Sort by',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...[
            {'key': 'newest', 'label': 'Newest first'},
            {'key': 'price_low', 'label': 'Price: Low to high'},
            {'key': 'price_high', 'label': 'Price: High to low'},
          ].map((opt) => GestureDetector(
                onTap: () => setState(() => _sortBy = opt['key']!),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: _sortBy == opt['key']
                        ? const Color(0xFFEAF3DE)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _sortBy == opt['key']
                          ? const Color(0xFF2D7A4F)
                          : Colors.grey.shade200,
                    ),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Text(opt['label']!,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: _sortBy == opt['key']
                                  ? const Color(0xFF2D7A4F)
                                  : Colors.black87)),
                    ),
                    if (_sortBy == opt['key'])
                      const Icon(Icons.check_circle,
                          color: Color(0xFF2D7A4F), size: 18),
                  ]),
                ),
              )),

          const SizedBox(height: 16),

          // Apply button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D7A4F),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                widget.onApply(_category, _maxPrice, _sortBy);
                Navigator.pop(context);
              },
              child: const Text('Apply filters',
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

// ── Active Filters Bar ────────────────────────────────────────────────────────

class _ActiveFiltersBar extends StatelessWidget {
  final String category;
  final double maxPrice;
  final String sortBy;
  final VoidCallback onClear;

  const _ActiveFiltersBar({
    required this.category,
    required this.maxPrice,
    required this.sortBy,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEAF3DE),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(children: [
        const Icon(Icons.filter_list, size: 14, color: Color(0xFF2D7A4F)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            [
              if (category != 'All') category,
              if (maxPrice < 500) 'Max ₵${maxPrice.toInt()}',
              if (sortBy != 'newest')
                sortBy == 'price_low' ? 'Price ↑' : 'Price ↓',
            ].join(' · '),
            style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF2D7A4F),
                fontWeight: FontWeight.w500),
          ),
        ),
        GestureDetector(
          onTap: onClear,
          child: const Text('Clear',
              style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF2D7A4F),
                  fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }
}

// ── Empty Search ──────────────────────────────────────────────────────────────

class _EmptySearch extends StatelessWidget {
  final String query;
  const _EmptySearch({required this.query});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_outlined,
              size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            query.isEmpty ? 'No listings found' : 'No results for "$query"',
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade500),
          ),
          const SizedBox(height: 6),
          Text('Try adjusting your filters or search terms',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
        ],
      ),
    );
  }
}