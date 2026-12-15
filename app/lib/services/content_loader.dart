import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/lesson.dart';
import '../models/project.dart';

/// 课程内容加载器：内容以 JSON 资产随 App 发布，云端只存进度。
class ContentLoader {
  static List<ModuleInfo>? _modules;
  static List<TermEntry>? _terms;
  static List<WorkshopProject>? _projects;
  static final Map<String, Future<Lesson>> _lessons = {};

  static Future<List<WorkshopProject>> projects() async {
    _projects ??= _parseList(
      await rootBundle.loadString('assets/learning/projects.json'),
      WorkshopProject.fromJson,
    );
    return _projects!;
  }

  static Future<List<ModuleInfo>> modules() async {
    _modules ??= _parseList(
      await rootBundle.loadString('assets/learning/modules.json'),
      ModuleInfo.fromJson,
    );
    return _modules!;
  }

  static Future<List<TermEntry>> terms() async {
    _terms ??= _parseList(
      await rootBundle.loadString('assets/learning/terms.json'),
      TermEntry.fromJson,
    );
    return _terms!;
  }

  static Future<Lesson> lesson(String id) {
    return _lessons.putIfAbsent(id, () async {
      final raw = await rootBundle.loadString('assets/learning/lessons/$id.json');
      return Lesson.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    });
  }

  static Future<Exam?> exam(String moduleId) async {
    try {
      final raw =
          await rootBundle.loadString('assets/learning/exams/$moduleId.json');
      return Exam.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<List<Lesson>> lessonsOf(ModuleInfo module) async {
    final list = <Lesson>[];
    for (final id in module.lessons) {
      list.add(await lesson(id));
    }
    return list;
  }

  static List<T> _parseList<T>(String raw, T Function(Map<String, dynamic>) f) {
    final arr = jsonDecode(raw) as List<dynamic>;
    return arr.map((e) => f((e as Map).cast<String, dynamic>())).toList();
  }
}
