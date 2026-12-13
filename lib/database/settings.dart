import 'package:drift/drift.dart';

class Settings extends Table {
  TextColumn get alarmSound => text()();
  BoolColumn get automaticBackups =>
      boolean().withDefault(const Constant(false))();
  TextColumn get backupPath => text().nullable()();
  IntColumn get buildNumber => integer().nullable()();
  TextColumn get cardioUnit => text()();
  BoolColumn get curveLines => boolean()();
  RealColumn get curveSmoothness => real().nullable()();
  BoolColumn get fillChartArea => boolean().withDefault(const Constant(true))();
  BoolColumn get durationEstimation =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get enableSound => boolean().withDefault(const Constant(true))();
  BoolColumn get explainedPermissions => boolean()();
  BoolColumn get groupHistory => boolean()();
  IntColumn get id => integer().autoIncrement()();
  TextColumn get longDateFormat => text()();
  TextColumn get localeOverride => text().nullable()();
  IntColumn get maxSets => integer()();
  BoolColumn get notifications => boolean().withDefault(const Constant(true))();
  BoolColumn get notificationPermissionRequested =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get peekGraph => boolean().withDefault(const Constant(false))();
  TextColumn get planTrailing => text()();
  BoolColumn get restTimers => boolean()();
  TextColumn get shortDateFormat => text()();
  BoolColumn get showBodyWeight =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get showCategories =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get showChartGridlines =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get showImages => boolean().withDefault(const Constant(true))();
  BoolColumn get showNotes => boolean().withDefault(const Constant(true))();
  BoolColumn get showGlobalProgress =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get showUnits => boolean()();
  TextColumn get strengthUnit => text()();
  BoolColumn get systemColors => boolean()();
  IntColumn get seedColor =>
      integer().withDefault(const Constant(0xFF673AB7))();
  TextColumn get tabs => text().withDefault(
    const Constant("HistoryPage,PlansPage,GraphsPage,TimerPage"),
  )();
  TextColumn get themeMode => text()();
  IntColumn get timerDuration => integer()();
  BoolColumn get vibrate => boolean()();
  IntColumn get warmupSets => integer().nullable()();
  BoolColumn get scrollableTabs =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get showGraphXAxis =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get showGraphLimit =>
      boolean().withDefault(const Constant(true))();
  TextColumn get progressPosition =>
      text().withDefault(const Constant("bottom"))();
  TextColumn get defaultGraphMetric =>
      text().withDefault(const Constant("bestWeight"))();
  TextColumn get defaultGraphPeriod =>
      text().withDefault(const Constant("day"))();
  IntColumn get defaultGraphLimit =>
      integer().withDefault(const Constant(30))();
  BoolColumn get defaultGraphTimeBasedXAxis =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get keepRinging => boolean().withDefault(const Constant(false))();
  BoolColumn get keepScreenOn => boolean().withDefault(const Constant(false))();
  BoolColumn get navigationAnimations =>
      boolean().withDefault(const Constant(true))();
  TextColumn get inputStyle =>
      text().withDefault(const Constant("underline"))();
}
