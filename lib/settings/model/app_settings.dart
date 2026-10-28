class AppSettings {
  final bool scheduleDndForClasses;
  final String dndWhen;
  final String dndTiming;
  final bool hasDndPermission;
  final bool notificationsAllowed;
  final String appearance;

  const AppSettings({
    this.scheduleDndForClasses = true,
    this.dndWhen = 'Every scheduled class',
    this.dndTiming = 'At class start → at class end',
    this.hasDndPermission = false,
    this.notificationsAllowed = true,
    this.appearance = 'Light',
  });

  AppSettings copyWith({
    bool? scheduleDndForClasses,
    String? dndWhen,
    String? dndTiming,
    bool? hasDndPermission,
    bool? notificationsAllowed,
    String? appearance,
  }) {
    return AppSettings(
      scheduleDndForClasses:
          scheduleDndForClasses ?? this.scheduleDndForClasses,
      dndWhen: dndWhen ?? this.dndWhen,
      dndTiming: dndTiming ?? this.dndTiming,
      hasDndPermission: hasDndPermission ?? this.hasDndPermission,
      notificationsAllowed:
          notificationsAllowed ?? this.notificationsAllowed,
      appearance: appearance ?? this.appearance,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'schedule_dnd': scheduleDndForClasses ? 1 : 0,
      'dnd_when': dndWhen,
      'dnd_timing': dndTiming,
      'has_dnd_permission': hasDndPermission ? 1 : 0,
      'notifications_allowed': notificationsAllowed ? 1 : 0,
      'appearance': appearance,
    };
  }

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      scheduleDndForClasses: (map['schedule_dnd'] as int? ?? 1) == 1,
      dndWhen: map['dnd_when'] as String? ?? 'Every scheduled class',
      dndTiming:
          map['dnd_timing'] as String? ?? 'At class start → at class end',
      hasDndPermission: (map['has_dnd_permission'] as int? ?? 0) == 1,
      notificationsAllowed: (map['notifications_allowed'] as int? ?? 1) == 1,
      appearance: map['appearance'] as String? ?? 'Light',
    );
  }
}

