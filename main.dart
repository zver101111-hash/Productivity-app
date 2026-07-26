import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:productivity_assistant/core/notifications/notification_service.dart';
import 'package:productivity_assistant/core/theme/app_theme.dart';
import 'package:productivity_assistant/presentation/navigation/app_router.dart';
import 'package:productivity_assistant/presentation/providers/settings_provider.dart';
import 'package:productivity_assistant/presentation/providers/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Notifications must be initialized before the app renders so that a
  // notification tap that cold-starts the app is handled correctly, and
  // so scheduling calls made from providers never race an uninitialized
  // plugin.
  await NotificationService.instance.init();

  runApp(const ProviderScope(child: ProductivityAssistantApp()));
}

class ProductivityAssistantApp extends ConsumerStatefulWidget {
  const ProductivityAssistantApp({super.key});

  @override
  ConsumerState<ProductivityAssistantApp> createState() =>
      _ProductivityAssistantAppState();
}

class _ProductivityAssistantAppState
    extends ConsumerState<ProductivityAssistantApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // On cold start, re-sync the notification schedule against the
    // database. This covers the case where the app was closed for a
    // while: any day that already has an entry (logged e.g. from a
    // notification-triggered quick flow) won't get re-scheduled, and any
    // newly-elapsed occurrences are pruned automatically by the
    // scheduler's "don't schedule times in the past" check.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(reminderControllerProvider.notifier).resyncSchedule();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-sync whenever the app comes back to the foreground too, in case
    // a day was completed while the app was backgrounded (e.g. the user
    // logged today's entry from a different tool or the reminder fired
    // and they later returned).
    if (state == AppLifecycleState.resumed) {
      ref.read(reminderControllerProvider.notifier).resyncSchedule();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Productivity Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      initialRoute: AppRoutes.home,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
