import 'package:ai_pm_assistant/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('未配置云端参数时进入演示模式并展示今日首页', (WidgetTester tester) async {
    await tester.pumpWidget(const AiPmApp());
    // 资源文件（课程/词典 JSON）为真实异步 I/O，需用 runAsync 等待加载
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('每日一学'), findsOneWidget);
    expect(find.text('今日打卡'), findsOneWidget);
    expect(find.textContaining('今日任务'), findsOneWidget);
  });
}
