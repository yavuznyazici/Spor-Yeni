import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app/app.dart';
import 'database/app_database.dart';
import 'providers/app_state.dart';
import 'providers/timer_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase.instance;
  final timer = TimerController(db);
  final app = AppState(db, timer);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: app),
        ChangeNotifierProvider<TimerController>.value(value: timer),
      ],
      child: const SporHayatApp(),
    ),
  );
  await app.init();
}
