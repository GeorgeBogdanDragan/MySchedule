import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';

import 'notification_service.dart';
import 'storage_service.dart';
import 'sync_service.dart';
import 'widget_service.dart';

const backgroundSyncTask = 'myschedule_sync';

/// Rulează periodic în fundal: aduce orarul din cloud și actualizează
/// widget-urile și notificările, fără să deschizi aplicația.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      final sync = SyncService();
      final key = await sync.getKey();
      if (key == null) return true;
      if (await sync.isDirty()) return true; // aplicația trimite singură modificările locale
      final remote = await sync.pull(key);
      if (remote == null) return true;
      final stamp = await sync.getStamp();
      if (remote.updatedAt == stamp) {
        await sync.markSynced();
        return true;
      }
      final storage = StorageService();
      await storage.saveEvents(remote.events);
      await storage.saveSemester(remote.semester);
      await storage.saveSpecials(remote.specials);
      await storage.saveExceptions(remote.exceptions);
      await sync.setStamp(remote.updatedAt);
      await sync.markSynced();
      await WidgetService.sync(
        remote.events,
        remote.semester,
        specials: remote.specials,
        exceptions: remote.exceptions,
      );
      final notifications = NotificationService();
      await notifications.initialize(requestPermission: false);
      await notifications.rescheduleAll(
        remote.events,
        remote.semester,
        specials: remote.specials,
        exceptions: remote.exceptions,
      );
      return true;
    } catch (_) {
      return false;
    }
  });
}

Future<void> registerBackgroundSync() async {
  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    backgroundSyncTask,
    backgroundSyncTask,
    frequency: const Duration(hours: 1),
    constraints: Constraints(networkType: NetworkType.connected),
  );
}
