import 'package:flutter/material.dart';

import '../models/visit.dart';
import '../theme/app_theme.dart';

class SyncBadge extends StatelessWidget {
  const SyncBadge({super.key, required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (status) {
      SyncStatus.synced => (
          AppTheme.forestSoft,
          AppTheme.forest,
          Icons.cloud_done_rounded
        ),
      SyncStatus.syncing => (
          AppTheme.skySoft,
          AppTheme.sky,
          Icons.cloud_sync_rounded
        ),
      SyncStatus.failed => (
          AppTheme.roseSoft,
          AppTheme.rose,
          Icons.cloud_off_rounded
        ),
      SyncStatus.pending => (
          AppTheme.amberSoft,
          AppTheme.amber,
          Icons.cloud_upload_rounded
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == SyncStatus.syncing)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: fg,
              ),
            )
          else
            Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
