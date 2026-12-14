import 'package:ai_pm_assistant/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('未注入云端参数时显示本地预览模式', (WidgetTester tester) async {
    await tester.pumpWidget(const AiPmApp());
    expect(find.text('本地预览模式'), findsOneWidget);
  });
}
