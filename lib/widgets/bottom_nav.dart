import 'package:flutter/material.dart';

class BottomNav extends StatelessWidget {
  final String active;
  final String role;

  const BottomNav({
    super.key,
    required this.active,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      margin: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 10),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [

          _navItem(context, Icons.home, "home", active),
          _navItem(context, Icons.shopping_cart, "orders", active),
          _navItem(context, Icons.map, "map", active),
          _navItem(context, Icons.person, "profile", active),

        ],
      ),
    );
  }

  Widget _navItem(
      BuildContext context,
      IconData icon,
      String label,
      String activeTab,
      ) {
    final isActive = label == activeTab;

    return GestureDetector(
      onTap: () {
        /// 🚀 Navigation logic (we expand later)
        if (label == "home") {
          Navigator.pushReplacementNamed(context, '/farmer');
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isActive ? const Color(0xFF2E7D32) : Colors.grey,
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isActive ? const Color(0xFF2E7D32) : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}