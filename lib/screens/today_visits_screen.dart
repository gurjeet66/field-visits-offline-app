import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/visit_card.dart';
import 'log_visit_screen.dart';

class TodayVisitsScreen extends StatelessWidget {
  const TodayVisitsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('EEEE, MMM d').format(DateTime.now());

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Field Visits'),
            actions: [
              if (state.canSimulateOffline) ...[
                Icon(
                  state.simulateOffline
                      ? Icons.signal_wifi_off_rounded
                      : Icons.wifi_rounded,
                  size: 18,
                  color: state.simulateOffline ? AppTheme.rose : AppTheme.slate,
                ),
                const SizedBox(width: 4),
                const Text('Offline', style: TextStyle(fontSize: 13)),
                Switch(
                  key: const ValueKey('offline-switch'),
                  value: state.simulateOffline,
                  onChanged: state.setSimulateOffline,
                ),
              ],
              IconButton(
                tooltip: 'Retry sync',
                onPressed: state.isSyncing ? null : () => state.retrySync(),
                icon: state.isSyncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded),
              ),
              const SizedBox(width: 4),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openLogVisit(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Log visit'),
          ),
          body: RefreshIndicator(
            color: AppTheme.forest,
            onRefresh: state.retrySync,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _Header(dateLabel: dateLabel, state: state)),
                if (state.simulateOffline)
                  const SliverToBoxAdapter(child: _OfflineBanner()),
                if (state.loading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.error != null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _Message(
                      icon: Icons.error_outline_rounded,
                      title: 'Could not load visits',
                      body: state.error!,
                      actionLabel: 'Try again',
                      onAction: state.bootstrap,
                    ),
                  )
                else if (state.visits.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _Message(
                      icon: Icons.storefront_outlined,
                      title: 'No visits yet today',
                      body:
                          'Log a shop visit offline or online. It stays on this phone until sync succeeds.',
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    sliver: SliverList.separated(
                      itemCount: state.visits.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final visit = state.visits[index];
                        return VisitCard(
                          visit: visit,
                          photoPath: state.photoPathFor(visit),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openLogVisit(BuildContext context) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LogVisitScreen(state: state),
      ),
    );
    if (created == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Visit saved on this phone. Syncing when possible.'),
        ),
      );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.dateLabel, required this.state});

  final String dateLabel;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF163A2C), Color(0xFF1F6B4A)],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dateLabel,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.75),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              state.visits.isEmpty
                  ? 'Ready for the field'
                  : '${state.visits.length} visit${state.visits.length == 1 ? '' : 's'} today',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _StatChip(
                  label: 'On device',
                  value: '${state.visits.length}',
                ),
                const SizedBox(width: 8),
                _StatChip(
                  label: 'Awaiting sync',
                  value: '${state.pendingCount}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.roseSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.rose.withValues(alpha: 0.25)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.signal_wifi_off_rounded, color: AppTheme.rose, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Offline mode is on. Visits are saved on this phone and every '
              'sync will fail until you switch it off.',
              style: TextStyle(color: AppTheme.rose, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: AppTheme.slate.withValues(alpha: 0.6)),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppTheme.slate,
              height: 1.45,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
