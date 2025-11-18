import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class NotificationDetailScreen extends StatefulWidget {
  final DocumentReference notificationRef;
  final Map<String, dynamic> notificationData;

  const NotificationDetailScreen({
    super.key,
    required this.notificationRef,
    required this.notificationData,
  });

  @override
  State<NotificationDetailScreen> createState() =>
      _NotificationDetailScreenState();
}

class _NotificationDetailScreenState extends State<NotificationDetailScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Map<String, dynamic>? _orderData;
  bool _isRead = false;

  @override
  void initState() {
    super.initState();
    final data = widget.notificationData;
    _isRead = data['isRead'] == true;

    final orderId = data['orderId'] as String?;
    if (orderId != null && orderId.isNotEmpty) {
      _loadOrder(orderId);
    }

    // --- REMOVED ---
    // The notification is now marked as read *before* navigating to this screen,
    // so we no longer need to do it here. This was the source of the race condition.
    // if (!_isRead) _setRead(true);
  }

  Future<void> _loadOrder(String orderId) async {
    try {
      final snap = await _firestore.collection('orders').doc(orderId).get();
      if (snap.exists) {
        setState(() {
          _orderData = snap.data();
        });
      }
    } catch (e) {
      debugPrint('Failed to load order: $e');
    }
  }

  Future<void> _setRead(bool read) async {
    // Avoid using context across async gaps.
    final messenger = ScaffoldMessenger.of(context);

    try {
      await widget.notificationRef.update({'isRead': read});
      setState(() {
        _isRead = read;
      });

      messenger.showSnackBar(
        SnackBar(content: Text(read ? 'Marked as read' : 'Marked as unread')),
      );
    } catch (e) {
      debugPrint('Failed to update read status: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Failed to update read status')),
      );
    }
  }

  Future<void> _deleteNotification() async {
    // Avoid using context across async gaps.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await widget.notificationRef.delete();

      messenger.showSnackBar(
        const SnackBar(content: Text('Notification deleted')),
      );
      navigator.pop();
    } catch (e) {
      debugPrint('Failed to delete notification: $e');
      messenger.showSnackBar(
        const SnackBar(content: Text('Failed to delete notification')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.notificationData;
    final Timestamp? ts = data['createdAt'] as Timestamp?;
    final created = ts != null
        ? DateFormat('MM/dd/yy hh:mm a').format(ts.toDate())
        : '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Notification',
            onPressed: _deleteNotification,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          data['title'] ?? 'No Title',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: _isRead
                                    ? FontWeight.normal
                                    : FontWeight.bold,
                              ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        _isRead
                            ? Icons.mark_email_read_outlined
                            : Icons.mark_email_unread,
                        color: _isRead
                            ? Colors.grey
                            : Theme.of(context).primaryColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    created,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    data['body'] ?? '',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  if (_orderData != null) ...[
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Associated Order Details',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Order ID: ${widget.notificationData['orderId']}',
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Total: ₱${(_orderData!['totalPrice'] ?? 0).toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(height: 8),
                            Chip(
                              label: Text(
                                'Status: ${_orderData!['status'] ?? 'Unknown'}',
                              ),
                              backgroundColor: Colors.blue.shade100,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Action Buttons
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.mark_email_unread_outlined),
                    label: const Text('Mark as Unread'),
                    onPressed: !_isRead ? null : () => _setRead(false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.mark_email_read),
                    label: const Text('Mark as Read'),
                    onPressed: _isRead ? null : () => _setRead(true),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
