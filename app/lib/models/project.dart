/// 实战工作坊模型：项目与作业。
class WorkshopProject {
  const WorkshopProject({
    required this.id,
    required this.lessonId,
    required this.title,
    required this.subtitle,
    required this.steps,
    required this.template,
    required this.rubric,
  });

  final String id;
  final String lessonId;
  final String title;
  final String subtitle;
  final List<String> steps;
  final String template;
  final String rubric;

  factory WorkshopProject.fromJson(Map<String, dynamic> j) => WorkshopProject(
        id: j['id'] as String? ?? '',
        lessonId: j['lessonId'] as String? ?? '',
        title: j['title'] as String? ?? '',
        subtitle: j['subtitle'] as String? ?? '',
        steps:
            (j['steps'] as List?)?.map((e) => e.toString()).toList() ?? const [],
        template: j['template'] as String? ?? '',
        rubric: j['rubric'] as String? ?? '',
      );
}

class Assignment {
  const Assignment({
    required this.id,
    required this.projectId,
    required this.content,
    required this.status,
    this.aiScore,
    this.aiFeedback,
  });

  final String id;
  final String projectId;
  final String content;
  final String status; // draft | graded
  final String? aiScore;
  final String? aiFeedback;

  bool get isGraded => status == 'graded';

  factory Assignment.fromJson(Map<String, dynamic> j) => Assignment(
        id: j['id'] as String? ?? '',
        projectId: j['project_id'] as String? ?? '',
        content: j['content'] as String? ?? '',
        status: j['status'] as String? ?? 'draft',
        aiScore: j['ai_score'] as String?,
        aiFeedback: j['ai_feedback'] as String?,
      );
}
