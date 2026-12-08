import 'dart:ui' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:spa_project/common/multi_bloc.dart';
import 'package:spa_project/main.dart';

void main() {
  testWidgets('app opens sign-in and validates an empty form offline', (
    tester,
  ) async {
    // Exercise the real app router without invoking storage or billing startup.
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MultiBloc(child: MyApp()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Đăng nhập tại đây'), findsOneWidget);
    final signIn = find.text('Đăng nhập');
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập số điện thoại'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
  });
}
