import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'screens/today_visits_screen.dart';
import 'services/photo_store.dart';
import 'services/sync_client.dart';
import 'services/sync_service.dart';
import 'services/visit_store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  final photoStore = PhotoStore();
  try {
    await photoStore.init();
  } catch (e) {
    debugPrint('Photos unavailable: $e');
  }

  final store = VisitStore();
  // Fake server: fails ~35% of uploads at random, and every upload while the
  // in-app "Offline" switch is on.
  final fakeServer = FakeSyncClient(failureRate: 0.35);
  final syncService = SyncService(store: store, client: fakeServer);
  final appState = AppState(
    syncService: syncService,
    autoRetryInterval: const Duration(seconds: 20),
    photoStore: photoStore,
    networkSimulator: fakeServer,
  );

  runApp(FieldVisitsApp(state: appState));
  await appState.bootstrap();
}

class FieldVisitsApp extends StatelessWidget {
  const FieldVisitsApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Visits',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: TodayVisitsScreen(state: state),
    );
  }
}
