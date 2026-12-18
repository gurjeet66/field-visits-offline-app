import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/visit.dart';
import '../theme/app_theme.dart';
import 'sync_badge.dart';

class VisitCard extends StatelessWidget {
  const VisitCard({super.key, required this.visit, this.photoPath});

  final Visit visit;

  /// Full path of the shop-front photo, if the visit has one.
  final String? photoPath;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat('h:mm a').format(visit.visitedAt.toLocal());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.shopName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        time,
                        style: const TextStyle(
                          color: AppTheme.slate,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                SyncBadge(status: visit.syncStatus),
              ],
            ),
            if (photoPath != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  File(photoPath!),
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.mist,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                visit.outcome.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.ink,
                ),
              ),
            ),
            if (visit.note.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                visit.note,
                style: const TextStyle(
                  color: AppTheme.slate,
                  height: 1.4,
                  fontSize: 14,
                ),
              ),
            ],
            if (visit.syncStatus == SyncStatus.failed &&
                visit.lastSyncError != null) ...[
              const SizedBox(height: 10),
              Text(
                visit.lastSyncError!,
                style: const TextStyle(
                  color: AppTheme.rose,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
