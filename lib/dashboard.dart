import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:mobile_tracker/models/notification_model.dart';
import 'package:mobile_tracker/services/ml_categorizer.dart';
import 'package:mobile_tracker/services/sensitive_data_filter.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late IO.Socket socket;
  late TabController _tabController;

  // Store notifications by category
  final Map<String, List<NotificationModel>> _notificationsByCategory = {
    'expense': [],
    'recharge': [],
    'subscription': [],
    'important_event': [],
    'offers_deals': [],
    'other': [],
  };

  // Track blocked notifications (sensitive data)
  int _blockedNotificationsCount = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _connectSocket();
  }

  @override
  void dispose() {
    _tabController.dispose();
    socket.disconnect();
    super.dispose();
  }

  void _connectSocket() {
    debugPrint("Attempting socket connection...");

    socket = IO.io(
      'https://socket-io-backend-production.up.railway.app',
      IO.OptionBuilder()
          .setTransports(['polling'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(5)
          .setReconnectionDelay(2000)
          .build(),
    );

    socket.onConnect((_) {
      debugPrint("Socket connected: ${socket.id}");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Connected to notification server'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    });

    socket.onDisconnect((_) {
      debugPrint("Socket disconnected");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Disconnected from server'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    });

    socket.onConnectError((err) {
      debugPrint("Connect error: $err");
    });

    socket.onError((err) {
      debugPrint("Socket error: $err");
    });

    socket.on('notification', (data) {
      debugPrint('Notification received: $data');
      _handleNotification(data);
    });

    socket.connect();
  }

  void _handleNotification(dynamic data) {
    try {
      // Parse the notification data
      String title = '';
      String body = '';
      String? appName;

      if (data is Map) {
        title =
            data['title']?.toString() ??
            data['notification']?['title']?.toString() ??
            '';
        body =
            data['body']?.toString() ??
            data['notification']?['body']?.toString() ??
            data['message']?.toString() ??
            '';
        appName = data['appName']?.toString() ?? data['package']?.toString();
      } else if (data is String) {
        body = data;
        title = 'Notification';
      }

      if (title.isEmpty && body.isEmpty) {
        debugPrint('Empty notification received');
        return;
      }

      // Check for sensitive data (OTP, passwords, etc.)
      if (SensitiveDataFilter.containsSensitiveData(title, body)) {
        debugPrint('Sensitive data detected - blocking notification');

        // Increment blocked notifications counter
        if (mounted) {
          setState(() {
            _blockedNotificationsCount++;
          });

          // Show a generic message that notification was blocked
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Notification blocked: Contains sensitive data ($_blockedNotificationsCount blocked)',
              ),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        return; // Block the notification completely
      }

      // Sanitize notification (remove any remaining sensitive patterns)
      final sanitized = SensitiveDataFilter.sanitizeNotification(title, body);
      if (sanitized == null) {
        debugPrint('Notification sanitization failed - blocking');
        return;
      }

      final sanitizedTitle = sanitized['title']!;
      final sanitizedBody = sanitized['body']!;

      // Categorize using ML-based categorizer
      final category = MLCategorizer.categorize(
        sanitizedTitle,
        sanitizedBody,
        appName: appName,
      );

      // Create notification model with sanitized data
      final notification = NotificationModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: sanitizedTitle,
        body: sanitizedBody,
        category: category,
        timestamp: DateTime.now(),
        appName: appName,
        metadata: data is Map ? Map<String, dynamic>.from(data) : null,
      );

      // Add to the appropriate category list
      if (mounted) {
        setState(() {
          _notificationsByCategory[category]?.insert(0, notification);
        });

        // Show a snackbar for new notification
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'New ${_getCategoryDisplayName(category)}: $sanitizedTitle',
            ),
            duration: const Duration(seconds: 2),
            action: SnackBarAction(
              label: 'View',
              onPressed: () {
                // Switch to the appropriate tab
                final categoryIndex = _getCategoryIndex(category);
                _tabController.animateTo(categoryIndex);
              },
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error handling notification: $e');
    }
  }

  int _getCategoryIndex(String category) {
    final categories = [
      'expense',
      'recharge',
      'subscription',
      'important_event',
      'offers_deals',
      'other',
    ];
    return categories.indexOf(category);
  }

  String _getCategoryDisplayName(String category) {
    switch (category) {
      case 'expense':
        return 'Expense';
      case 'recharge':
        return 'Recharge';
      case 'subscription':
        return 'Subscription';
      case 'important_event':
        return 'Important Event';
      case 'offers_deals':
        return 'Offers & Deals';
      default:
        return 'Other';
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'expense':
        return Icons.payment;
      case 'recharge':
        return Icons.phone_android;
      case 'subscription':
        return Icons.subscriptions;
      case 'important_event':
        return Icons.event_note;
      case 'offers_deals':
        return Icons.local_offer;
      default:
        return Icons.notifications;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'expense':
        return Colors.red;
      case 'recharge':
        return Colors.blue;
      case 'subscription':
        return Colors.purple;
      case 'important_event':
        return Colors.orange;
      case 'offers_deals':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text("Notification Dashboard"),
            if (_blockedNotificationsCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange, width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shield, size: 16, color: Colors.orange),
                    const SizedBox(width: 4),
                    Text(
                      '$_blockedNotificationsCount',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(
              icon: Icon(Icons.payment),
              text:
                  'Expense (${_notificationsByCategory['expense']?.length ?? 0})',
            ),
            Tab(
              icon: Icon(Icons.phone_android),
              text:
                  'Recharge (${_notificationsByCategory['recharge']?.length ?? 0})',
            ),
            Tab(
              icon: Icon(Icons.subscriptions),
              text:
                  'Subscription (${_notificationsByCategory['subscription']?.length ?? 0})',
            ),
            Tab(
              icon: Icon(Icons.event_note),
              text:
                  'Important (${_notificationsByCategory['important_event']?.length ?? 0})',
            ),
            Tab(
              icon: Icon(Icons.local_offer),
              text:
                  'Offers (${_notificationsByCategory['offers_deals']?.length ?? 0})',
            ),
            Tab(
              icon: Icon(Icons.notifications),
              text: 'Other (${_notificationsByCategory['other']?.length ?? 0})',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildNotificationList('expense'),
          _buildNotificationList('recharge'),
          _buildNotificationList('subscription'),
          _buildNotificationList('important_event'),
          _buildNotificationList('offers_deals'),
          _buildNotificationList('other'),
        ],
      ),
    );
  }

  Widget _buildNotificationList(String category) {
    final notifications = _notificationsByCategory[category] ?? [];

    if (notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _getCategoryIcon(category),
              size: 64,
              color: _getCategoryColor(category).withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No ${_getCategoryDisplayName(category)} notifications yet',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: notifications.length,
      itemBuilder: (context, index) {
        final notification = notifications[index];
        return _buildNotificationCard(notification);
      },
    );
  }

  Widget _buildNotificationCard(NotificationModel notification) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 2,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getCategoryColor(
            notification.category,
          ).withOpacity(0.2),
          child: Icon(
            _getCategoryIcon(notification.category),
            color: _getCategoryColor(notification.category),
          ),
        ),
        title: Text(
          notification.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(notification.body),
            const SizedBox(height: 4),
            Row(
              children: [
                if (notification.appName != null) ...[
                  Icon(Icons.apps, size: 12, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    notification.appName!,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(width: 12),
                ],
                Icon(Icons.access_time, size: 12, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  _formatTimestamp(notification.timestamp),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }
}
