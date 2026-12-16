import 'package:flutter/foundation.dart';

import 'learning_repository.dart';

/// 全局学习状态：完成课时、打卡、今日学习分钟。
/// 任何页面更新，所有监听页面即时刷新（解决延迟与不刷新问题）。
class LearningState extends ChangeNotifier {
  LearningState._();
  static final LearningState instance = LearningState._();

  Set<String> completed = {};
  Set<String> checkinDates = {};
  int todayMinutes = 0;
  int weekMinutes = 0;
  bool initialized = false;

  static String todayStr() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> init() async {
    completed = await LearningRepository.completedLessons();
    checkinDates = await LearningRepository.checkinDates();
    todayMinutes = await LearningRepository.todayMinutes();
    weekMinutes = await LearningRepository.weekMinutes();
    initialized = true;
    notifyListeners();
  }

  Future<void> markDone(String lessonId) async {
    if (completed.contains(lessonId)) return;
    completed.add(lessonId);
    notifyListeners();
    await LearningRepository.markLessonDone(lessonId);
  }

  bool isCheckedIn() => checkinDates.contains(todayStr());

  Future<void> checkIn() async {
    if (isCheckedIn()) return;
    checkinDates.add(todayStr());
    notifyListeners();
    await LearningRepository.checkIn(todayMinutes);
  }

  /// 学习计时累加并异步持久化。
  Future<void> addMinutes(int minutes) async {
    if (minutes <= 0) return;
    todayMinutes += minutes;
    notifyListeners();
    await LearningRepository.addMinutesToToday(minutes);
  }
}
