import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final _notifications = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();
    // Se establece una zona horaria por defecto (Latinoamérica). En el futuro se puede usar flutter_timezone para que sea el del dispositivo.
    try {
      tz.setLocalLocation(tz.getLocation('America/Mexico_City')); 
    } catch (_) {}

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_notification'),
      iOS: DarwinInitializationSettings(),
    );
    await _notifications.initialize(settings: settings);

    // Solicitar permisos en Android 13+
    _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
    _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestExactAlarmsPermission();
  }

  // --- 💧 HIDRATACIÓN (ID: 10, 11, 12, 13) ---
  static Future<void> scheduleHydrationAlerts(bool active) async {
    if (!active) {
      await _notifications.cancel(id: 10);
      await _notifications.cancel(id: 11);
      await _notifications.cancel(id: 12);
      await _notifications.cancel(id: 13);
      return;
    }
    await _scheduleDaily(id: 10, title: '💧 DESPERTAR METABÓLICO', body: 'Bebe agua para activar tu metabolismo en la mañana.', hour: 9, minute: 0);
    await _scheduleDaily(id: 11, title: '💧 AETHER: HIDRATACIÓN', body: 'Guerrero, tus células necesitan hidratación. Toma un vaso.', hour: 12, minute: 0);
    await _scheduleDaily(id: 12, title: '💧 AETHER: RECARGA', body: 'Mantén el flujo constante. Un vaso de agua te dará energía.', hour: 17, minute: 0);
    await _scheduleDaily(id: 13, title: '💧 AETHER: ÓPTIMO', body: 'Última recarga fuerte del día. Prepara la recuperación.', hour: 21, minute: 0);
  }

  // --- 🔥 RUTINA / ENTRENAMIENTO (ID: 50, 51, 52) ---
  static Future<void> scheduleRoutineAlerts(bool active) async {
    if (!active) {
      await _notifications.cancel(id: 50);
      await _notifications.cancel(id: 51);
      await _notifications.cancel(id: 52);
      return;
    }
    await _scheduleDaily(id: 50, title: '🔥 HORA DE ENTRAR EN MODO HIERRO', body: 'Si ya despertaste, es hora de destrozar los límites.', hour: 7, minute: 0);
    await _scheduleDaily(id: 51, title: '🔥 AETHER: ENTRENAMIENTO', body: 'El hierro frío te espera. Mantén la disciplina hoy.', hour: 11, minute: 0);
    await _scheduleDaily(id: 52, title: '🔥 ÚLTIMO LLAMADO', body: 'La tarde es tuya. Levanta pesado y no hay excusas.', hour: 15, minute: 0);
  }

  // --- 🎒 EQUIPO (ID: 30, 31) ---
  static Future<void> scheduleEquipmentAlerts(bool active) async {
    if (!active) {
      await _notifications.cancel(id: 30);
      await _notifications.cancel(id: 31);
      return;
    }
    await _scheduleDaily(id: 30, title: '🎒 PREPÁRATE', body: 'El hierro te llama. Prepara tu equipo y enfoca tu mente.', hour: 5, minute: 30);
    await _scheduleDaily(id: 31, title: '🎒 ÚLTIMA REVISIÓN', body: 'Recoge tu botella, accesorios y vámonos a entrenar.', hour: 6, minute: 0);
  }

  // --- 💤 SUEÑO (ID: 40, 41) ---
  static Future<void> scheduleSleepAlerts(bool active) async {
    if (!active) {
      await _notifications.cancel(id: 40);
      await _notifications.cancel(id: 41);
      return;
    }
    await _scheduleDaily(id: 40, title: '🌙 PREPARACIÓN DE SUEÑO', body: 'Baja las luces. Empieza a desconectarte de las redes.', hour: 21, minute: 30);
    await _scheduleDaily(id: 41, title: '🌙 HIGIENE DEL SUEÑO', body: 'Apaga las pantallas. El músculo crece mientras descansas. A dormir.', hour: 22, minute: 30);
  }

  // --- 🍎 SABIDURÍA/GUARDIÁN (ID: 20) ---
  static Future<void> showWisdomTip(String title, String body) async {
    await _notifications.show(
      id: 20,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('wisdom_id', 'Sabiduría/Guardián', importance: Importance.high),
      ),
    );
  }

  // --- 🔮 TEST INMEDIATO (ID: 99) ---
  static Future<void> testNotification() async {
    await _notifications.show(
      id: 99,
      title: '⚡ CONEXIÓN AETHER ESTABLECIDA',
      body: 'Las notificaciones push están funcionando correctamente en tu sistema.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('test_id', 'Pruebas', importance: Importance.max, priority: Priority.high, enableVibration: true, playSound: true),
      ),
    );
  }

  // --- HELPER PARA PROGRAMAR DIARIO ---
  static Future<void> _scheduleDaily({required int id, required String title, required String body, required int hour, required int minute}) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _notifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('daily_alarms_id', 'Recordatorios Diarios', importance: Importance.max, priority: Priority.high),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time, // Para que se repita cada día a la misma hora
    );
  }
}
