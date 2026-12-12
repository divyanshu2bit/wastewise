import 'package:flutter/material.dart';
import 'app/wastewise_app.dart';
import 'data/inventory_repository.dart';
import 'data/supabase_services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/expiry_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = LocalInventoryRepository();
  await repository.initialize();
  final notifications = ExpiryNotificationService();
  await notifications.initialize();
  SupabaseClient? client;
  String? startupError;
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
      client = Supabase.instance.client;
    } catch (error) {
      startupError = 'Supabase could not start: $error';
    }
  }
  final activeRepository = client == null
      ? repository
      : SupabaseInventoryRouter(
          local: repository,
          cloud: SupabaseInventoryRepository(client),
          client: client,
        );
  runApp(
    WasteWiseApp(
      repository: activeRepository,
      supabaseClient: client,
      startupError: startupError,
      notifications: notifications,
    ),
  );
}
