import 'package:workmanager/workmanager.dart';
import 'notification_service.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      // Initialize notification service
      final notificationService = NotificationService();
      await notificationService.initialize();

      // Show alert notification
      final beepCount = inputData?['beepCount'] ?? 3;
      await notificationService.showAlertNotification(
        beepCount: beepCount,
        customTitle: 'Alert Me - Reminder',
      );

      return true;
    } catch (e) {
      return false;
    }
  });
}

class BackgroundTaskService {
  static const String alertTaskName = 'alertmeTask';

  static Future<void> initializeBackgroundTasks() async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );
  }

  static Future<void> schedulePeriodicAlert({
    required Duration interval,
    required int beepCount,
  }) async {
    await Workmanager().registerPeriodicTask(
      alertTaskName,
      alertTaskName,
      frequency: interval,
      inputData: {
        'beepCount': beepCount,
      },
    );
  }

  static Future<void> cancelPeriodicAlert() async {
    await Workmanager().cancelByUniqueName(alertTaskName);
  }
}
