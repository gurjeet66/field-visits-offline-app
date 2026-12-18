import 'package:field_visits/app_state.dart';
import 'package:field_visits/main.dart';
import 'package:field_visits/services/sync_client.dart';
import 'package:field_visits/services/sync_service.dart';
import 'package:field_visits/services/visit_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows today screen and opens log form', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = VisitStore(prefs: await SharedPreferences.getInstance());
    final syncService = SyncService(
      store: store,
      client: FakeSyncClient(delay: Duration.zero, failureRate: 0),
      baseRetryDelay: Duration.zero,
    );
    final state = AppState(syncService: syncService);
    await state.bootstrap();

    await tester.pumpWidget(FieldVisitsApp(state: state));
    await tester.pumpAndSettle();

    expect(find.text('Field Visits'), findsOneWidget);
    expect(find.text('No visits yet today'), findsOneWidget);

    await tester.tap(find.text('Log visit'));
    await tester.pumpAndSettle();

    expect(find.text('Shop name'), findsOneWidget);
    expect(find.text('Save visit'), findsOneWidget);
  });

  testWidgets('logging a visit saves it and shows it as synced',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = VisitStore(prefs: await SharedPreferences.getInstance());
    final state = AppState(
      syncService: SyncService(
        store: store,
        client: FakeSyncClient(delay: Duration.zero, failureRate: 0),
        baseRetryDelay: Duration.zero,
      ),
    );
    await state.bootstrap();

    await tester.pumpWidget(FieldVisitsApp(state: state));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log visit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Shop name'),
      'Corner Mart',
    );
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();

    expect(find.text('Corner Mart'), findsOneWidget);
    expect(find.text('Synced'), findsOneWidget);
    expect((await store.loadAll()).single.shopName, 'Corner Mart');
  });

  testWidgets('offline switch turns on offline mode and shows a banner',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = VisitStore(prefs: await SharedPreferences.getInstance());
    final client = FakeSyncClient(delay: Duration.zero, failureRate: 0);
    final state = AppState(
      syncService: SyncService(
        store: store,
        client: client,
        baseRetryDelay: Duration.zero,
      ),
      networkSimulator: client,
    );
    await state.bootstrap();

    await tester.pumpWidget(FieldVisitsApp(state: state));
    await tester.pumpAndSettle();
    expect(find.textContaining('Offline mode is on'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('offline-switch')));
    await tester.pumpAndSettle();

    expect(client.offline, isTrue);
    expect(find.textContaining('Offline mode is on'), findsOneWidget);
  });
}
