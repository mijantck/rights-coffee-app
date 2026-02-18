import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/order_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/auth_service.dart';
import '../widgets/order_card.dart';
import '../widgets/qr_dialog.dart';

class EmployeeDashboard extends StatefulWidget {
  final UserModel user;

  const EmployeeDashboard({super.key, required this.user});

  @override
  State<EmployeeDashboard> createState() => _EmployeeDashboardState();
}

class _EmployeeDashboardState extends State<EmployeeDashboard> {
  final FirebaseService _firebaseService = FirebaseService();
  final _customMessageController = TextEditingController();

  UserModel? _selectedStaff;

  final List<Map<String, dynamic>> _quickItems = [
    {'name': 'Coffee', 'icon': Icons.coffee, 'emoji': '☕', 'color': Colors.brown},
    {'name': 'Tea', 'icon': Icons.emoji_food_beverage, 'emoji': '🍵', 'color': Colors.green},
    {'name': 'Water', 'icon': Icons.water_drop, 'emoji': '💧', 'color': Colors.blue},
    {'name': 'Snacks', 'icon': Icons.cookie, 'emoji': '🍪', 'color': Colors.orange},
  ];

  @override
  void dispose() {
    _customMessageController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder(String item, {String? customMessage}) async {
    try {
      final order = OrderModel(
        id: const Uuid().v4(),
        userId: widget.user.id,
        userName: widget.user.name,
        desk: widget.user.desk,
        item: item,
        customMessage: customMessage,
        status: 'pending',
        timestamp: DateTime.now(),
        targetStaffId: _selectedStaff?.id,
        targetStaffName: _selectedStaff?.name,
      );

      await _firebaseService.createOrder(order);

      if (!mounted) return;

      final targetText = _selectedStaff != null
          ? ' to ${_selectedStaff!.name}'
          : '';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$item ordered$targetText!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showStaffSelectionDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StreamBuilder<List<UserModel>>(
          stream: _firebaseService.getStaffStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final staffList = snapshot.data ?? [];

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Select Staff',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey[200],
                    child: const Icon(Icons.groups, color: Colors.grey),
                  ),
                  title: const Text('All Staff'),
                  subtitle: const Text('Send to everyone'),
                  trailing: _selectedStaff == null
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : null,
                  onTap: () {
                    setState(() => _selectedStaff = null);
                    Navigator.pop(context);
                  },
                ),
                const Divider(),
                if (staffList.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No staff available'),
                  )
                else
                  ...staffList.map((staff) => ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.teal[100],
                          child: Text(
                            staff.name[0].toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.teal,
                            ),
                          ),
                        ),
                        title: Text(staff.name),
                        subtitle: Text('Desk: ${staff.desk}'),
                        trailing: _selectedStaff?.id == staff.id
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : null,
                        onTap: () {
                          setState(() => _selectedStaff = staff);
                          Navigator.pop(context);
                        },
                      )),
                const SizedBox(height: 16),
              ],
            );
          },
        );
      },
    );
  }

  void _showCustomOrderDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Custom Request'),
        content: TextField(
          controller: _customMessageController,
          decoration: InputDecoration(
            hintText: 'What do you need?',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          maxLines: 3,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_customMessageController.text.trim().isNotEmpty) {
                _placeOrder('Custom', customMessage: _customMessageController.text.trim());
                _customMessageController.clear();
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.brown,
              foregroundColor: Colors.white,
            ),
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    await AuthService().logout();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 900;
    final isTablet = screenWidth > 600 && screenWidth <= 900;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (isDesktop) ...[
              Image.asset('assets/logo.png', height: 36),
              const SizedBox(width: 12),
            ],
            Text('Hi, ${widget.user.name}'),
          ],
        ),
        backgroundColor: Colors.brown,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (isDesktop)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: Chip(
                  avatar: const Icon(Icons.location_on, size: 16, color: Colors.brown),
                  label: Text('Desk: ${widget.user.desk}'),
                  backgroundColor: Colors.brown.shade50,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.qr_code),
            tooltip: 'Share App',
            onPressed: () => QRDialog.show(context),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: isDesktop
          ? _buildDesktopLayout()
          : _buildMobileLayout(isTablet: isTablet),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Left Panel - Order Section
        Expanded(
          flex: 2,
          child: Container(
            color: Colors.grey.shade50,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStaffSelector(),
                  const SizedBox(height: 32),
                  const Text(
                    'Quick Order',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  _buildQuickOrderGrid(crossAxisCount: 4),
                  const SizedBox(height: 24),
                  _buildCustomRequestButton(),
                ],
              ),
            ),
          ),
        ),
        // Divider
        Container(width: 1, color: Colors.grey.shade300),
        // Right Panel - Orders History
        Expanded(
          flex: 1,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                color: Colors.white,
                child: const Row(
                  children: [
                    Icon(Icons.history, color: Colors.brown),
                    SizedBox(width: 8),
                    Text(
                      'Recent Orders',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(child: _buildOrdersList()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout({bool isTablet = false}) {
    return Column(
      children: [
        // Desk info (mobile only)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          color: Colors.brown.shade50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.location_on, size: 18, color: Colors.brown),
              const SizedBox(width: 4),
              Text(
                'Desk: ${widget.user.desk}',
                style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.brown),
              ),
            ],
          ),
        ),
        _buildStaffSelector(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Quick Order',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _buildQuickOrderGrid(crossAxisCount: isTablet ? 4 : 4),
              const SizedBox(height: 16),
              _buildCustomRequestButton(),
            ],
          ),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Text(
                'My Orders',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Text('Recent', style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
        Expanded(child: _buildOrdersList()),
      ],
    );
  }

  Widget _buildStaffSelector() {
    return InkWell(
      onTap: _showStaffSelectionDialog,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              _selectedStaff == null ? Icons.groups : Icons.person,
              color: Colors.teal,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Send order to:',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  Text(
                    _selectedStaff?.name ?? 'All Staff',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickOrderGrid({required int crossAxisCount}) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1,
      ),
      itemCount: _quickItems.length,
      itemBuilder: (context, index) {
        final item = _quickItems[index];
        return _QuickOrderCard(
          name: item['name'],
          emoji: item['emoji'],
          color: item['color'],
          onTap: () => _placeOrder(item['name']),
        );
      },
    );
  }

  Widget _buildCustomRequestButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _showCustomOrderDialog,
        icon: const Icon(Icons.edit),
        label: const Text('Custom Request'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildOrdersList() {
    return StreamBuilder<List<OrderModel>>(
      stream: _firebaseService.getUserOrdersStream(widget.user.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final orders = snapshot.data ?? [];

        if (orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inbox, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 8),
                Text('No orders yet', style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            return OrderCard(order: orders[index], isStaffView: false);
          },
        );
      },
    );
  }
}

class _QuickOrderCard extends StatelessWidget {
  final String name;
  final String emoji;
  final Color color;
  final VoidCallback onTap;

  const _QuickOrderCard({
    required this.name,
    required this.emoji,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text(emoji, style: const TextStyle(fontSize: 28))),
              const SizedBox(height: 4),
              Text(
                name,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color.withOpacity(0.8),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
