import 'package:flutter/material.dart';

import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/order_model.dart';
import '../providers/product_provider.dart';

class FarmerOrdersScreen extends StatefulWidget {
  final bool embedded;
  const FarmerOrdersScreen({super.key, this.embedded = false});

  @override
  State<FarmerOrdersScreen> createState() => _FarmerOrdersScreenState();
}

class _FarmerOrdersScreenState extends State<FarmerOrdersScreen> {
  String _selectedStatus = 'all';

  final _statusFilters = [
    {'key': 'all', 'label': 'All'},
    {'key': 'pending', 'label': 'Pending'},
    {'key': 'confirmed', 'label': 'Confirmed'},
    {'key': 'completed', 'label': 'Completed'},
    {'key': 'cancelled', 'label': 'Cancelled'},
  ];

  List<OrderModel> _filtered(List<OrderModel> orders) {
    if (_selectedStatus == 'all') return orders;
    return orders.where((o) => o.status == _selectedStatus).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final orders = _filtered(provider.recentOrders);

    final body = Column(
      children: [
        // ── Status filter chips ──────────────────────────────
        Container(
          color: Colors.white,
          padding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
                children: _statusFilters.map((f) {
                  final selected = _selectedStatus == f['key'];
                  return GestureDetector(
                    onTap: () =>
                        setState(() => _selectedStatus = f['key']!),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF2D7A4F)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF2D7A4F)
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: Text(f['label']!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: selected
                                ? Colors.white
                                : Colors.grey.shade600,
                          )),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // ── Order count summary ──────────────────────────────
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Text(
                  '${orders.length} order${orders.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                      fontSize: 13,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                // Pending badge
                if (provider.recentOrders
                    .where((o) => o.status == 'pending')
                    .isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${provider.recentOrders.where((o) => o.status == 'pending').length} pending',
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF92400E)),
                    ),
                  ),
              ],
            ),
          ),

          // ── Orders list ──────────────────────────────────────
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : orders.isEmpty
                    ? _EmptyOrders(status: _selectedStatus)
                    : RefreshIndicator(
                        onRefresh: () => context
                            .read<ProductProvider>()
                            .loadFarmerProducts(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: orders.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) => _OrderCard(
                            order: orders[i],
                            onStatusChanged: (newStatus) => context
                                .read<ProductProvider>()
                                .updateOrderStatus(orders[i].id, newStatus),
                          ),
                        ),
                      ),
          ),
        ],
      );

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D7A4F),
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('My Orders',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            onPressed: () =>
                context.read<ProductProvider>().loadAllFarmerOrders(),
          ),
        ],
      ),
      body: body,
    );
  }
}

// ── Order Card ───────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final ValueChanged<String> onStatusChanged;

  const _OrderCard({
    required this.order,
    required this.onStatusChanged,
  });

  Color get _statusColor {
    switch (order.status) {
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'confirmed':
        return const Color(0xFF10B981);
      case 'completed':
        return const Color(0xFF6366F1);
      case 'cancelled':
        return const Color(0xFFEF4444);
      default:
        return Colors.grey;
    }
  }

  Color get _statusBg {
    switch (order.status) {
      case 'pending':
        return const Color(0xFFFEF3C7);
      case 'confirmed':
        return const Color(0xFFD1FAE5);
      case 'completed':
        return const Color(0xFFEEF2FF);
      case 'cancelled':
        return const Color(0xFFFEE2E2);
      default:
        return Colors.grey.shade100;
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays}d ago';
  }

  Future<void> _callBuyer() async {
    final uri = Uri(scheme: 'tel', path: order.buyerPhone);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _smsBuyer(String message) async {
    final uri = Uri(
      scheme: 'sms',
      path: order.buyerPhone,
      queryParameters: {'body': message},
    );
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  void _showActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _OrderActionSheet(
        order: order,
        onStatusChanged: onStatusChanged,
        onCall: _callBuyer,
        onSms: _smsBuyer,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showActionSheet(context),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            // ── Card header ────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(
                children: [
                  // Buyer avatar
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFFEAF3DE),
                    child: Text(
                      order.buyerName.isNotEmpty
                          ? order.buyerName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D7A4F),
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.buyerName,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14)),
                        Text(_timeAgo(order.createdAt),
                            style: const TextStyle(
                                fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                  ),
                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      order.status[0].toUpperCase() +
                          order.status.substring(1),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _statusColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: Colors.grey.shade100),

            // ── Order details ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                children: [
                  // Product icon
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF3DE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.eco,
                        color: Color(0xFF2D7A4F), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.productName,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                          '${order.quantity} ${order.unit} × ₵${order.unitPrice.toStringAsFixed(0)}',
                          style: const TextStyle(
                              fontSize: 12, color: Colors.grey),
                        ),
                        if (order.negotiatedPrice != null)
                          Text(
                            'Negotiated: ₵${order.negotiatedPrice!.toStringAsFixed(0)}',
                            style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF4F46E5),
                                fontWeight: FontWeight.w500),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₵${(order.negotiatedPrice ?? order.totalPrice).toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D7A4F),
                        ),
                      ),
                      const Text('total',
                          style:
                              TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),

            // ── Pickup location ────────────────────────────────
            if (order.pickupLocation != null) ...[
              Divider(height: 1, color: Colors.grey.shade100),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                child: Row(children: [
                  const Icon(Icons.location_on_outlined,
                      size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(order.pickupLocation!,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.grey)),
                ]),
              ),
            ],

            // ── Action buttons ─────────────────────────────────
            if (order.status == 'pending' ||
                order.status == 'confirmed') ...[
              Divider(height: 1, color: Colors.grey.shade100),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                child: Row(children: [
                  // Call button
                  _ActionBtn(
                    icon: Icons.call_outlined,
                    label: 'Call',
                    color: const Color(0xFF2D7A4F),
                    onTap: _callBuyer,
                  ),
                  const SizedBox(width: 8),
                  // SMS button
                  _ActionBtn(
                    icon: Icons.sms_outlined,
                    label: 'SMS',
                    color: const Color(0xFF4F46E5),
                    onTap: () => _smsBuyer(
                      'Hi ${order.buyerName}, your order for '
                      '${order.quantity} ${order.unit} of '
                      '${order.productName} is ${order.status}.',
                    ),
                  ),
                  const Spacer(),
                  // Main CTA
                  if (order.status == 'pending')
                    _ConfirmBtn(
                      label: 'Confirm order',
                      color: const Color(0xFF2D7A4F),
                      onTap: () => onStatusChanged('confirmed'),
                    )
                  else if (order.status == 'confirmed')
                    _ConfirmBtn(
                      label: 'Mark ready',
                      color: const Color(0xFF6366F1),
                      onTap: () => onStatusChanged('completed'),
                    ),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Order Action Bottom Sheet ─────────────────────────────────────────────────

class _OrderActionSheet extends StatelessWidget {
  final OrderModel order;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onCall;
  final Function(String) onSms;

  const _OrderActionSheet({
    required this.order,
    required this.onStatusChanged,
    required this.onCall,
    required this.onSms,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text(order.productName,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold)),
          Text('Order from ${order.buyerName}',
              style: const TextStyle(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 20),

          // Contact actions
          const Text('CONTACT BUYER',
              style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: _SheetBtn(
                icon: Icons.call_outlined,
                label: 'Call buyer',
                color: const Color(0xFF2D7A4F),
                onTap: () {
                  Navigator.pop(context);
                  onCall();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SheetBtn(
                icon: Icons.sms_outlined,
                label: 'Send SMS',
                color: const Color(0xFF4F46E5),
                onTap: () {
                  Navigator.pop(context);
                  onSms('Hi ${order.buyerName}, your order for '
                      '${order.quantity} ${order.unit} of '
                      '${order.productName} is ready for pickup.');
                },
              ),
            ),
          ]),

          const SizedBox(height: 20),

          // Status actions
          const Text('UPDATE STATUS',
              style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5)),
          const SizedBox(height: 8),

          if (order.status == 'pending') ...[
            _StatusTile(
              icon: Icons.check_circle_outline,
              label: 'Confirm this order',
              sub: 'Notify buyer that order is accepted',
              color: const Color(0xFF10B981),
              onTap: () {
                onStatusChanged('confirmed');
                Navigator.pop(context);
              },
            ),
            _StatusTile(
              icon: Icons.cancel_outlined,
              label: 'Cancel order',
              sub: 'Decline this order request',
              color: const Color(0xFFEF4444),
              onTap: () {
                onStatusChanged('cancelled');
                Navigator.pop(context);
              },
            ),
          ] else if (order.status == 'confirmed') ...[
            _StatusTile(
              icon: Icons.done_all_outlined,
              label: 'Mark as completed',
              sub: 'Buyer has received the produce',
              color: const Color(0xFF6366F1),
              onTap: () {
                onStatusChanged('completed');
                Navigator.pop(context);
              },
            ),
            _StatusTile(
              icon: Icons.cancel_outlined,
              label: 'Cancel order',
              sub: 'Cancel this confirmed order',
              color: const Color(0xFFEF4444),
              onTap: () {
                onStatusChanged('cancelled');
                Navigator.pop(context);
              },
            ),
          ] else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline,
                    size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  'This order is ${order.status}. No further actions.',
                  style: const TextStyle(
                      fontSize: 12, color: Colors.grey),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}

// ── Reusable small widgets ────────────────────────────────────────────────────

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: color.withOpacity(0.3)),
          borderRadius: BorderRadius.circular(8),
          color: color.withOpacity(0.06),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: color)),
        ]),
      ),
    );
  }
}

class _ConfirmBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ConfirmBtn(
      {required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
      ),
    );
  }
}

class _SheetBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _SheetBtn(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: color)),
          ],
        ),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  final IconData icon;
  final String label, sub;
  final Color color;
  final VoidCallback onTap;
  const _StatusTile(
      {required this.icon,
      required this.label,
      required this.sub,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: color)),
                Text(sub,
                    style: const TextStyle(
                        fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: color.withOpacity(0.5)),
        ]),
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  final String status;
  const _EmptyOrders({required this.status});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            status == 'all'
                ? 'No orders yet'
                : 'No $status orders',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade500),
          ),
          const SizedBox(height: 6),
          Text(
            'Orders from buyers will appear here',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }
}