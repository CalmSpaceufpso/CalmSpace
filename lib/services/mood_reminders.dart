// Notificaciones locales de "Apoyo diario".
// Basado en el servicio de recordatorios de la rama HU-12 / HU-14.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'support_messages.dart';

/// Preferencias del paciente. Se guardan en `users/{uid}.dailySupport`.
@immutable
class DailySupport {
  const DailySupport({
    this.enabled = false,
    this.morning = false,
    this.afternoon = false,
    this.night = false,
    this.topic = defaultSupportTopic,
  });

  /// [fallbackTopic] se usa mientras el paciente no haya elegido uno.
  factory DailySupport.fromMap(Object? value, {String? fallbackTopic}) {
    final map = value is Map ? value : const {};
    final saved = map['topic'];
    final topic = supportTopics.contains(saved)
        ? saved as String
        : supportTopics.contains(fallbackTopic)
            ? fallbackTopic!
            : defaultSupportTopic;

    return DailySupport(
      enabled: map['enabled'] == true,
      morning: map['morning'] == true,
      afternoon: map['afternoon'] == true,
      night: map['night'] == true,
      topic: topic,
    );
  }

  final bool enabled;
  final bool morning;
  final bool afternoon;
  final bool night;
  final String topic;

  /// Momentos elegidos, que equivalen a mensajes por día.
  int get count => [morning, afternoon, night].where((on) => on).length;

  bool get active => enabled && count > 0;

  /// "Mañana, Noche" o "Desactivado".
  String get label => active
      ? [
          if (morning) 'Mañana',
          if (afternoon) 'Tarde',
          if (night) 'Noche',
        ].join(', ')
      : 'Desactivado';

  DailySupport copyWith({
    bool? enabled,
    bool? morning,
    bool? afternoon,
    bool? night,
    String? topic,
  }) =>
      DailySupport(
        enabled: enabled ?? this.enabled,
        morning: morning ?? this.morning,
        afternoon: afternoon ?? this.afternoon,
        night: night ?? this.night,
        topic: topic ?? this.topic,
      );

  Map<String, Object> toMap() => {
        'enabled': enabled,
        'morning': morning,
        'afternoon': afternoon,
        'night': night,
        'topic': topic,
      };

  @override
  bool operator ==(Object other) =>
      other is DailySupport &&
      other.enabled == enabled &&
      other.morning == morning &&
      other.afternoon == afternoon &&
      other.night == night &&
      other.topic == topic;

  @override
  int get hashCode => Object.hash(enabled, morning, afternoon, night, topic);
}

abstract final class MoodReminders {
  static const int morningHour = 8;
  static const int afternoonHour = 16;
  static const int nightHour = 20;

  static const int _morningId = 1002;
  static const int _afternoonId = 1003;
  static const int _nightId = 1001;

  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void>? _ready;

  /// Solo en el móvil: la web y el escritorio no pueden programar avisos.
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> _initialize() => _ready ??= _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // Los permisos se piden al activar, no al abrir la app.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );

  /// Pide permiso para mostrar notificaciones.
  static Future<bool> requestPermission() async {
    if (!isSupported) return false;
    await _initialize();

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(
            alert: true, badge: true, sound: true) ??
        false;
  }

  /// Deja programadas exactamente las notificaciones de [settings].
  static Future<void> apply(DailySupport settings) async {
    if (!isSupported) return;
    await _initialize();
    for (final id in [_morningId, _afternoonId, _nightId]) {
      await _plugin.cancel(id);
    }
    if (!settings.active) return;

    final (morning, afternoon, night) =
        supportMessages[settings.topic] ?? supportMessages[defaultSupportTopic]!;
    if (settings.morning) await _schedule(_morningId, morningHour, morning);
    if (settings.afternoon) {
      await _schedule(_afternoonId, afternoonHour, afternoon);
    }
    if (settings.night) await _schedule(_nightId, nightHour, night);
  }

  /// Al cerrar sesión no deben quedar avisos.
  static Future<void> cancelAll() => apply(const DailySupport());

  static Future<void> _schedule(int id, int hour, String message) async {
    final now = DateTime.now();
    var next = DateTime(now.year, now.month, now.day, hour);
    if (!next.isAfter(now)) {
      next = DateTime(now.year, now.month, now.day + 1, hour);
    }

    await _plugin.zonedSchedule(
      id,
      'Un momento para ti',
      message,
      // El mismo instante expresado en UTC; se repite cada día a esa hora.
      tz.TZDateTime.from(next, tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'calm_space_mood_channel',
          'Apoyo diario',
          channelDescription: 'Mensajes cortos para cuidarte durante el día',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      // Sin el permiso especial de alarmas exactas: puede variar unos minutos.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}
