import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/order_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';
import '../widgets/order_card.dart';
import '../widgets/qr_dialog.dart';

class StaffDashboard extends StatefulWidget {
  final UserModel user;

  const StaffDashboard({super.key, required this.user});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard>
    with SingleTickerProviderStateMixin {
  final FirebaseService _firebaseService = FirebaseService();
  final NotificationService _notificationService = NotificationService();
  late TabController _tabController;

  int _lastOrderCount = 0;
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initNotificationsAndListen();
  }

  Future<void> _initNotificationsAndListen() async {
    await _notificationService.initialize();
    final granted = await _notificationService.requestPermissions();
    debugPrint('Notification permission: $granted');

    await Future.delayed(const Duration(seconds: 2));
    _listenForNewOrders();
  }

  List<String> _knownOrderIds = [];

  void _listenForNewOrders() {
    _firebaseService.getPendingOrdersForStaff(widget.user.id).listen((orders) {
      debugPrint('Orders received: ${orders.length}, last count: $_lastOrderCount');

      setState(() => _pendingCount = orders.length);

      // Find new orders that we haven't seen before
      for (final order in orders) {
        if (!_knownOrderIds.contains(order.id) && _knownOrderIds.isNotEmpty) {
          // This is a new order
          final isTargetedToMe = order.targetStaffId == widget.user.id;
          final isGlobalOrder = order.targetStaffId == null;

          // Only notify if:
          // 1. Order is specifically targeted to this staff, OR
          // 2. Order is global (no specific target)
          if (isTargetedToMe || isGlobalOrder) {
            String title;
            String body;

            if (isTargetedToMe) {
              // Targeted order - more urgent
              title = '🔔 Order For You!';
              body = '${order.userName} specifically requested YOU for ${order.item} (Desk: ${order.desk})';
            } else {
              // Global order
              title = 'New Order';
              body = '${order.userName} wants ${order.item} (Desk: ${order.desk})';
            }

            debugPrint('New order detected! Targeted to me: $isTargetedToMe');
            _notificationService.showOrderNotification(
              title: title,
              body: body,
              playAlarmSound: isTargetedToMe, // Only play alarm for targeted orders
            );
          }
        }
      }

      // Update known order IDs
      _knownOrderIds = orders.map((o) => o.id).toList();
      _lastOrderCount = orders.length;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    await AuthService().logout();
  }

  void _openQRPage() {
    QRDialog.show(context);
  }

  Future<void> _markAsDone(String orderId) async {
    try {
      await _firebaseService.updateOrderStatus(orderId, 'done');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Order marked as done!'),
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

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 900;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (isDesktop) ...[
              Image.asset('assets/logo.png', height: 36),
              const SizedBox(width: 12),
            ],
            const Text('Staff Dashboard'),
          ],
        ),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (isDesktop)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                child: Chip(
                  avatar: const Icon(Icons.person, size: 16, color: Colors.teal),
                  label: Text(widget.user.name),
                  backgroundColor: Colors.teal.shade50,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.qr_code),
            tooltip: 'QR Codes',
            onPressed: _openQRPage,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
          const SizedBox(width: 8),
        ],
        bottom: isDesktop
            ? null
            : TabBar(
                controller: _tabController,
                indicatorColor: Colors.white,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white70,
                tabs: [
                  Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.pending_actions, size: 20),
                        const SizedBox(width: 8),
                        const Text('Pending'),
                        if (_pendingCount > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$_pendingCount',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Tab(text: 'All Today', icon: Icon(Icons.list_alt, size: 20)),
                ],
              ),
      ),
      body: isDesktop ? _buildDesktopLayout() : _buildMobileLayout(),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Sidebar
        Container(
          width: 280,
          color: Colors.teal.shade50,
          child: Column(
            children: [
              const SizedBox(height: 24),
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.teal,
                child: Text(
                  widget.user.name[0].toUpperCase(),
                  style: const TextStyle(fontSize: 32, color: Colors.white),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.user.name,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                'Desk: ${widget.user.desk}',
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 32),
              _buildStatCard(
                icon: Icons.pending_actions,
                label: 'Pending Orders',
                count: _pendingCount,
                color: Colors.orange,
              ),
              const SizedBox(height: 16),
              StreamBuilder<List<OrderModel>>(
                stream: _firebaseService.getTodayOrdersForStaff(widget.user.id),
                builder: (context, snapshot) {
                  final done = snapshot.data?.where((o) => o.status == 'done').length ?? 0;
                  return _buildStatCard(
                    icon: Icons.check_circle,
                    label: 'Completed Today',
                    count: done,
                    color: Colors.green,
                  );
                },
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: _openQRPage,
                  icon: const Icon(Icons.qr_code),
                  label: const Text('Share QR Codes'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        // Main content
        Expanded(
          child: Column(
            children: [
              // Tabs
              Container(
                color: Colors.white,
                child: TabBar(
                  controller: _tabController,
                  labelColor: Colors.teal,
                  unselectedLabelColor: Colors.grey,
                  indicatorColor: Colors.teal,
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.pending_actions),
                          const SizedBox(width: 8),
                          const Text('Pending'),
                          if (_pendingCount > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$_pendingCount',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.list_alt),
                          SizedBox(width: 8),
                          Text('All Today'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOrdersGrid(
                      stream: _firebaseService.getPendingOrdersForStaff(widget.user.id),
                      emptyMessage: 'No pending orders',
                      emptyIcon: Icons.check_circle_outline,
                    ),
                    _buildOrdersGrid(
                      stream: _firebaseService.getTodayOrdersForStaff(widget.user.id),
                      emptyMessage: 'No orders today',
                      emptyIcon: Icons.inbox_outlined,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildOrdersList(
          stream: _firebaseService.getPendingOrdersForStaff(widget.user.id),
          emptyMessage: 'No pending orders',
          emptyIcon: Icons.check_circle_outline,
        ),
        _buildOrdersList(
          stream: _firebaseService.getTodayOrdersForStaff(widget.user.id),
          emptyMessage: 'No orders today',
          emptyIcon: Icons.inbox_outlined,
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersGrid({
    required Stream<List<OrderModel>> stream,
    required String emptyMessage,
    required IconData emptyIcon,
  }) {
    return StreamBuilder<List<OrderModel>>(
      stream: stream,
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
                Icon(emptyIcon, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 8),
                Text(emptyMessage, style: TextStyle(color: Colors.grey[600], fontSize: 16)),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 400,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.3,
          ),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return _DesktopOrderCard(
              order: order,
              onMarkDone: order.status == 'pending' ? () => _markAsDone(order.id) : null,
            );
          },
        );
      },
    );
  }

  Widget _buildOrdersList({
    required Stream<List<OrderModel>> stream,
    required String emptyMessage,
    required IconData emptyIcon,
  }) {
    return StreamBuilder<List<OrderModel>>(
      stream: stream,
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
                Icon(emptyIcon, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 8),
                Text(
                  '$emptyMessage\nPull to refresh',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            return OrderCard(
              order: order,
              isStaffView: true,
              onMarkDone: order.status == 'pending' ? () => _markAsDone(order.id) : null,
            );
          },
        );
      },
    );
  }
}

class _DesktopOrderCard extends StatelessWidget {
  final OrderModel order;
  final VoidCallback? onMarkDone;

  const _DesktopOrderCard({required this.order, this.onMarkDone});

  String _getEmoji(String item) {
    switch (item.toLowerCase()) {
      case 'coffee':
        return '☕';
      case 'tea':
        return '🍵';
      case 'water':
        return '💧';
      case 'snacks':
        return '🍪';
      default:
        return '📝';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPending = order.status == 'pending';

    return Card(
      elevation: isPending ? 4 : 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: isPending
              ? Border.all(color: Colors.orange.shade200, width: 2)
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(_getEmoji(order.item), style: const TextStyle(fontSize: 36)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.item,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        order.userName,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isPending ? Colors.orange.shade100 : Colors.green.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isPending ? 'Pending' : 'Done',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isPending ? Colors.orange.shade800 : Colors.green.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text('Desk: ${order.desk}', style: TextStyle(color: Colors.grey[600])),
                const Spacer(),
                Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  _formatTime(order.timestamp),
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
            if (order.customMessage != null && order.customMessage!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  order.customMessage!,
                  style: TextStyle(color: Colors.grey[700], fontStyle: FontStyle.italic),
                ),
              ),
            ],
            if (onMarkDone != null) ...[
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onMarkDone,
                  icon: const Icon(Icons.check),
                  label: const Text('Mark as Done'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour > 12 ? time.hour - 12 : (time.hour == 0 ? 12 : time.hour);
    final amPm = time.hour >= 12 ? 'PM' : 'AM';
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute $amPm';
  }
}
