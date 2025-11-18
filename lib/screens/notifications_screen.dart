import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ecommerce_app/screens/notification_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final User? _user = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final String? uid = _user?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: _user == null
          ? const Center(child: Text('Please log in.'))
          : StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('notifications')
                  .where('userId', isEqualTo: uid)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('You have no notifications.'),
                  );
                }

                final notifications = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final notificationDoc = notifications[index];
                    final notificationData =
                        notificationDoc.data() as Map<String, dynamic>;

                    final title = notificationData['title'] ?? 'Notification';
                    final body = notificationData['body'] ?? '';
                    final isRead = notificationData['isRead'] ?? false;
                    final Timestamp? timestamp =
                        notificationData['createdAt'] as Timestamp?;
                    final String formattedDate = timestamp != null
                        ? DateFormat(
                            'MM/dd/yyyy hh:mm a',
                          ).format(timestamp.toDate())
                        : 'Unknown date';

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      color: isRead ? Colors.white : Colors.blue.shade50,
                      child: ListTile(
                        title: Text(
                          title,
                          style: TextStyle(
                            fontWeight: isRead
                                ? FontWeight.normal
                                : FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(body),
                            const SizedBox(height: 4),
                            Text(
                              formattedDate,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        trailing: isRead
                            ? null
                            : Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                        onTap: () {
                          // --- FIX: Mark as read BEFORE navigating ---
                          // This prevents the StreamBuilder from rebuilding during the push animation.
                          if (!isRead) {
                            notificationDoc.reference.update({'isRead': true});
                          }

                          // --- FIX: Pass the UPDATED data to the detail screen ---
                          // This ensures the detail screen starts with the correct state.
                          final updatedData = {
                            ...notificationData,
                            'isRead': true,
                          };

                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => NotificationDetailScreen(
                                notificationRef: notificationDoc.reference,
                                notificationData: updatedData,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
