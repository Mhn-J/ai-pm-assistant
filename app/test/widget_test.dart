import 'package:ai_pm_assistant/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('未配置云端参数时进入演示模式并展示示例资讯', (WidgetTester tester) async {
    await tester.pumpWidget(const AiPmApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('演示模式'), findsOneWidget);
    expect(find.textContaining('AI 十大趋势'), findsOneWidget);
  });
}
