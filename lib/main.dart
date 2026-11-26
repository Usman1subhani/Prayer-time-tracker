import 'package:flutter/material.dart';

import 'app.dart';
import 'core/app_settings.dart';
import 'core/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await AppSettings.load();
  await NotificationService.initialize();
  runApp(AzanApp(settings: settings));
}
