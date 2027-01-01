import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/store.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wine,
        foregroundColor: lightGold,
        title: Text('Notifications', style: serif(22, color: lightGold)),
        actions: [
          TextButton(
            onPressed: store.markAllNotificationsRead,
            child: const Text(
              'Mark all read',
              style: TextStyle(color: lightGold),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (_, _) => ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: store.notifications.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final n = store.notifications[i];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: n.isRead
                    ? const Color(0xFFFFF8F0)
                    : const Color(0xFFFFEFD9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: n.isRead ? gold.withValues(alpha: 0.4) : gold,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: wine.withValues(alpha: 0.12),
                    child: const Icon(
                      Icons.notifications_active_outlined,
                      color: wine,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                n.title,
                                style: TextStyle(
                                  fontWeight: n.isRead
                                      ? FontWeight.w600
                                      : FontWeight.w800,
                                  color: wine,
                                ),
                              ),
                            ),
                            Text(
                              n.time,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(n.body, style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
