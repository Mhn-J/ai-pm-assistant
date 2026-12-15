import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/lesson.dart';
import '../models/project.dart';
import 'content_updater.dart';

/// 课程内容加载器：优先读取热更新下载的新内容，缺失时回退内置资源。
class ContentLoader {
  static List<ModuleInfo>? _modules;
  static List<TermEntry>? _terms;
  static List<WorkshopProject>? _projects;
  static final Map<String, Future<Lesson>> _lessons = {};
  static final Map<String, Future<Exam?>> _exams = {};

  static Future<String> _load(String relPath) {
    return ContentUpdater.loadContent(
        relPath, () => rootBundle.loadString('assets/learning/$relPath'));
  }

  static Future<List<ModuleInfo>> modules() async {
    _modules ??=
        _parseList(await _load('modules.json'), ModuleInfo.fromJson);
    return _modules!;
  }

  static Future<List<TermEntry>> terms() async {
    _terms ??= _parseList(await _load('terms.json'), TermEntry.fromJson);
    return _terms!;
  }

  static Future<List<WorkshopProject>> projects() async {
    _projects ??=
        _parseList(await _load('projects.json'), WorkshopProject.fromJson);
    return _projects!;
  }

  static Future<Lesson> lesson(String id) {
    return _lessons.putIfAbsent(id, () async {
      final raw = await _load('lessons/$id.json');
      return Lesson.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    });
  }

  static Future<Exam?> exam(String moduleId) {
    return _exams.putIfAbsent(moduleId, () async {
      try {
        final raw = await _load('exams/$moduleId.json');
        return Exam.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        return null;
      }
    });
  }

  static Future<List<Lesson>> lessonsOf(ModuleInfo module) async {
    final list = <Lesson>[];
    for (final id in module.lessons) {
      list.add(await lesson(id));
    }
    return list;
  }

  /// 内容更新后清空缓存（让下次加载使用新内容）。
  static void resetCache() {
    _modules = null;
    _terms = null;
    _projects = null;
    _lessons.clear();
    _exams.clear();
  }

  static List<T> _parseList<T>(String raw, T Function(Map<String, dynamic>) f) {
    final arr = jsonDecode(raw) as List<dynamic>;
    return arr.map((e) => f((e as Map).cast<String, dynamic>())).toList();
  }
}
