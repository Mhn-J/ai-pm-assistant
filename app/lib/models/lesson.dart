/// 学习内容模型：模块、课程、块、测验、任务、术语。
class LessonBlock {
  const LessonBlock({
    required this.t,
    this.x,
    this.items,
    this.title,
    this.w,
    this.head,
    this.rows,
  });

  final String t; // p | h | ul | tip | table | term | case
  final String? x;
  final List<String>? items;
  final String? title;
  final String? w;
  final List<String>? head;
  final List<List<String>>? rows;

  factory LessonBlock.fromJson(Map<String, dynamic> j) {
    final rawX = j['x'];
    return LessonBlock(
      t: j['t'] as String? ?? 'p',
      x: rawX is String ? rawX : null,
      items: rawX is List ? rawX.map((e) => e.toString()).toList() : null,
      title: j['title'] as String?,
      w: j['w'] as String?,
      head: (j['head'] as List?)?.map((e) => e.toString()).toList(),
      rows: (j['rows'] as List?)
          ?.map((r) => (r as List).map((e) => e.toString()).toList())
          .toList(),
    );
  }
}

class QuizItem {
  const QuizItem({
    required this.q,
    required this.t,
    required this.e,
    this.opts,
    this.answerIndex = 0,
  });

  final String q;
  final String t; // single | judge
  final String e;
  final List<String>? opts;
  final int answerIndex;

  bool get isJudge => t == 'judge';

  factory QuizItem.fromJson(Map<String, dynamic> j) {
    final t = j['t'] as String? ?? 'single';
    final a = j['a'];
    int index;
    if (t == 'judge') {
      index = a == true ? 0 : 1;
    } else {
      index = (a is num) ? a.toInt() : 0;
    }
    return QuizItem(
      q: j['q'] as String? ?? '',
      t: t,
      e: j['e'] as String? ?? '',
      opts: t == 'judge'
          ? const ['正确', '错误']
          : (j['opts'] as List?)?.map((e) => e.toString()).toList(),
      answerIndex: index,
    );
  }
}

class TaskItem {
  const TaskItem({
    required this.title,
    required this.doStep,
    required this.standard,
    required this.example,
  });

  final String title;
  final String doStep;
  final String standard;
  final String example;

  factory TaskItem.fromJson(Map<String, dynamic> j) => TaskItem(
        title: j['title'] as String? ?? '',
        doStep: j['do'] as String? ?? '',
        standard: j['standard'] as String? ?? '',
        example: j['example'] as String? ?? '',
      );
}

class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.module,
    required this.minutes,
    required this.intro,
    required this.blocks,
    required this.keyPoints,
    required this.terms,
    required this.quiz,
    this.task,
    this.level = 'required',
    this.keywords = const [],
  });

  final String id;
  final String title;
  final int module;
  final int minutes;
  final String intro;
  final List<LessonBlock> blocks;
  final List<String> keyPoints;
  final List<String> terms;
  final List<QuizItem> quiz;
  final TaskItem? task;
  final String level;
  final List<String> keywords;

  bool get isRequired => level != 'advanced';

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        id: j['id'] as String? ?? '',
        title: j['title'] as String? ?? '',
        module: (j['module'] as num?)?.toInt() ?? 0,
        minutes: (j['minutes'] as num?)?.toInt() ?? 5,
        intro: j['intro'] as String? ?? '',
        blocks: (j['blocks'] as List?)
                ?.map((e) => LessonBlock.fromJson((e as Map).cast<String, dynamic>()))
                .toList() ??
            const [],
        keyPoints:
            (j['keyPoints'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        terms:
            (j['terms'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        quiz: (j['quiz'] as List?)
                ?.map((e) => QuizItem.fromJson((e as Map).cast<String, dynamic>()))
                .toList() ??
            const [],
        task: j['task'] == null
            ? null
            : TaskItem.fromJson((j['task'] as Map).cast<String, dynamic>()),
        level: j['level'] as String? ?? 'required',
        keywords:
            (j['keywords'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );
}

class ModuleInfo {
  const ModuleInfo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.weeks,
    required this.lessons,
  });

  final int id;
  final String title;
  final String subtitle;
  final String icon;
  final String weeks;
  final List<String> lessons;

  factory ModuleInfo.fromJson(Map<String, dynamic> j) => ModuleInfo(
        id: (j['id'] as num).toInt(),
        title: j['title'] as String? ?? '',
        subtitle: j['subtitle'] as String? ?? '',
        icon: j['icon'] as String? ?? 'flag',
        weeks: j['weeks'] as String? ?? '',
        lessons: (j['lessons'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );
}

class TermEntry {
  const TermEntry({
    required this.id,
    required this.word,
    required this.explain,
    required this.analogy,
    this.lessons = const [],
  });

  final String id;
  final String word;
  final String explain;
  final String analogy;
  final List<String> lessons;

  factory TermEntry.fromJson(Map<String, dynamic> j) => TermEntry(
        id: j['id'] as String? ?? '',
        word: j['word'] as String? ?? '',
        explain: j['explain'] as String? ?? '',
        analogy: j['analogy'] as String? ?? '',
        lessons:
            (j['lessons'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );
}

/// 模块结业测验。
class Exam {
  const Exam({
    required this.module,
    required this.title,
    required this.passScore,
    required this.questions,
  });

  final int module;
  final String title;
  final double passScore;
  final List<QuizItem> questions;

  factory Exam.fromJson(Map<String, dynamic> j) => Exam(
        module: (j['module'] as num?)?.toInt() ?? 0,
        title: j['title'] as String? ?? '结业测验',
        passScore: (j['passScore'] as num?)?.toDouble() ?? 0.7,
        questions: (j['questions'] as List?)
                ?.map((e) =>
                    QuizItem.fromJson((e as Map).cast<String, dynamic>()))
                .toList() ??
            const [],
      );
}
