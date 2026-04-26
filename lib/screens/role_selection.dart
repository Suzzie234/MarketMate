import 'package:flutter/material.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 48),

              // ── Heading ──────────────────────────────────────────
              const Text(
                'Welcome to\nMarketMate',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'How would you like to use the app?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF757575),
                ),
              ),

              const SizedBox(height: 48),

              // ── Farmer card ───────────────────────────────────────
              _RoleCard(
                title: "I'm a Farmer",
                subtitle: 'List and sell your fresh produce',
                icon: Icons.agriculture_rounded,
                bgColor: const Color(0xFF1B5E20),
                iconBgColor: const Color(0xFF2E7D32),
                onTap: () => Navigator.pushNamed(
                  context,
                  '/register',
                  arguments: 'farmer',
                ),
              ),

              const SizedBox(height: 16),

              // ── Buyer card ────────────────────────────────────────
              _RoleCard(
                title: "I'm a Buyer",
                subtitle: 'Browse and buy fresh local produce',
                icon: Icons.shopping_bag_rounded,
                bgColor: const Color(0xFF4CAF50),
                iconBgColor: const Color(0xFF66BB6A),
                onTap: () => Navigator.pushNamed(
                  context,
                  '/register',
                  arguments: 'buyer',
                ),
              ),

              const Spacer(),

              // ── Footer note ───────────────────────────────────────
              const Padding(
                padding: EdgeInsets.only(bottom: 32),
                child: Text(
                  'You can switch roles anytime in settings',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFFAAAAAA),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Role Card ─────────────────────────────────────────────────────────────────

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color bgColor;
  final Color iconBgColor;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.bgColor,
    required this.iconBgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            // ── Subtle + pattern in background ───────────────────
            Positioned.fill(
              child: CustomPaint(painter: _PlusPainter()),
            ),

            // ── Card content ──────────────────────────────────────
            Row(
              children: [
                // Icon box
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),

                // Text
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Plus pattern painter ──────────────────────────────────────────────────────

class _PlusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.07)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const spacing = 28.0;
    const armLen = 7.0;

    for (double x = 0; x < size.width + spacing; x += spacing) {
      for (double y = 0; y < size.height + spacing; y += spacing) {
        // Horizontal arm
        canvas.drawLine(
          Offset(x - armLen, y),
          Offset(x + armLen, y),
          paint,
        );
        // Vertical arm
        canvas.drawLine(
          Offset(x, y - armLen),
          Offset(x, y + armLen),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}