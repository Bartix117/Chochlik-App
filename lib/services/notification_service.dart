import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/task.dart';

class NotificationService
{
    static final NotificationService instance = NotificationService._init();
    final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

    NotificationService._init();

    bool get _isMobile => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
    int _notificationId(String taskId) => taskId.hashCode & 0x7FFFFFFF;

    Future<void> init() async 
    {
        if (!_isMobile) return;

        tz.initializeTimeZones();

    
        const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
        const iosSettings= DarwinInitializationSettings();
        const settings = InitializationSettings(android: androidSettings, iOS: iosSettings,);
        await _plugin.initialize(settings:settings);
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();
        await androidPlugin?.requestExactAlarmsPermission();
    }
    
    Future<void> scheduleTaskNotification(Task task) async
    {
        if(!_isMobile) return;
        if(task.isDone||task.startTime==null)
        {
            await cancelTaskNotification(task.id);
            return;
        }
        final dateParts = task.date.split('-');
        final timeParts = task.startTime!.split(':');
        final scheduledLocal=DateTime(int.parse(dateParts[0]),int.parse(dateParts[1]),int.parse(dateParts[2]),int.parse(timeParts[0]),int.parse(timeParts[1]));

        if (!scheduledLocal.isAfter(DateTime.now())) {
            await cancelTaskNotification(task.id);
            return;
        }

        const details = NotificationDetails(
            android:AndroidNotificationDetails(
                'tasks_channel',
                'Przypomnienia o zadaniach',
                channelDescription: 'Powiadomienia o nadchodzących zadaniach',
                importance: Importance.max,
                priority: Priority.high,
            ),
            iOS:DarwinNotificationDetails(),
        );

        final tzDate = tz.TZDateTime.from(scheduledLocal,tz.local);
        final int id=_notificationId(task.id);

        await _plugin.cancel(id:id);

        try {
            await _plugin.zonedSchedule(
                id: id,
                title: 'Czas na zadanie!',
                body: task.title,
                scheduledDate: tzDate,
                notificationDetails: details,
                androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            );
            } catch (_) {
            await _plugin.zonedSchedule(
                id: id,
                title: 'Czas na zadanie!',
                body: task.title,
                scheduledDate: tzDate,
                notificationDetails: details,
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            );
            }
        }

        Future<void> cancelTaskNotification(String taskId) async {
            if (!_isMobile) return;
            await _plugin.cancel(id: _notificationId(taskId));
        }
        }
