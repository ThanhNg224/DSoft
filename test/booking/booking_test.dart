import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:spa_project/base_project/api/exception.dart';
import 'package:spa_project/common/multi_bloc.dart';
import 'package:spa_project/features/booking/domain/booking_repository.dart';
import 'package:spa_project/view/book/bloc/book_bloc.dart';
import 'package:spa_project/view/book/book_screen.dart';
import 'package:spa_project/view/book_detail/book_detail_screen.dart';

void main() {
  final today = DateTime(2026, 1, 18);
  final sample = BookingSummary(
    id: 12,
    name: 'Khách thử nghiệm',
    serviceName: 'Dịch vụ thử nghiệm',
    epochSeconds:
        today.add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000,
  );
  BookingSnapshot snapshot() =>
      BookingSnapshot(list: [sample], calendar: [sample]);

  setUpAll(() => initializeDateFormatting('vi_VN'));

  test(
    'calendar indexes local days once without dropping undated list rows',
    () {
      const undated = BookingSummary(id: 14);
      final data = BookingSnapshot(
        list: [sample, undated],
        calendar: [sample, undated],
      );
      expect(data.list.map((it) => it.id), [12, 14]);
      expect(data.onDay(DateTime.utc(2026, 1, 18)), [sample]);
      expect(data.onDay(today.add(const Duration(days: 1))), isEmpty);
      expect(() => data.onDay(today).clear(), throwsUnsupportedError);
    },
  );

  test('shop reset clears old data and ignores a late refresh', () async {
    final repository = _FakeBookingRepository();
    final bloc = BookBloc(repository, today: today);
    addTearDown(bloc.close);

    final first = bloc.load(reset: true);
    repository.requests[0].complete(snapshot());
    await first;
    expect(bloc.state.listBook, [sample]);

    final previousShop = bloc.load(reset: false);
    final newShop = bloc.load(reset: true);
    expect(bloc.state.snapshot, isNull);
    repository.requests[2].complete(BookingSnapshot(list: [], calendar: []));
    await newShop;
    repository.requests[1].complete(snapshot());
    await previousShop;
    expect(bloc.state.listBook, isEmpty);
    expect(bloc.state.onDay(today), isEmpty);
  });

  test(
    'refresh waits for the fetch and keeps visible data on failure',
    () async {
      final repository = _FakeBookingRepository();
      final bloc = BookBloc(repository, today: today);
      addTearDown(bloc.close);
      final first = bloc.load(reset: true);
      repository.requests[0].complete(snapshot());
      await first;

      final pending = bloc.load(reset: false);
      expect(bloc.state.listBook, [sample]);
      expect(bloc.state.isLoading, isTrue);
      repository.requests[1].completeError(
        const BookingFailure(BookingFailureKind.timeout),
      );
      await pending;
      expect(bloc.state.failure, BookingFailureKind.timeout);
      expect(bloc.state.isLoading, isFalse);
      expect(bloc.state.listBook, [sample]);
    },
  );

  testWidgets(
    'real booking screen retries and switches from calendar to list',
    (tester) async {
      final repository = _FakeBookingRepository();
      final bloc = BookBloc(repository, today: today);
      addTearDown(bloc.close);
      await tester.pumpWidget(
        MultiBloc(
          child: MaterialApp(
            home: BlocProvider.value(value: bloc, child: const BookScreen()),
            routes: {
              BookDetailScreen.router: (context) {
                final id = ModalRoute.of(context)!.settings.arguments;
                return Scaffold(
                  body: TextButton(
                    onPressed: () => Navigator.pop(context, Result.isOk),
                    child: Text('Lưu lịch $id'),
                  ),
                );
              },
            },
          ),
        ),
      );
      expect(repository.requests, hasLength(1));
      repository.requests[0].completeError(
        const BookingFailure(BookingFailureKind.connection),
      );
      await tester.pumpAndSettle();
      expect(find.text('Không có kết nối mạng.'), findsOneWidget);
      await tester.tap(find.text('Thử lại'));
      await tester.pump();
      expect(repository.requests, hasLength(2));
      repository.requests[1].complete(snapshot());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Tên khách hàng'), findsNothing);

      await tester.tap(find.text('18'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Khách thử nghiệm'), findsOneWidget);
      Navigator.of(tester.element(find.text('Khách thử nghiệm'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.byKey(const Key('booking-view-toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Tên khách hàng'), findsOneWidget);
      expect(find.text('Khách thử nghiệm'), findsOneWidget);
      expect(find.text('Dịch vụ thử nghiệm'), findsOneWidget);

      await tester.tap(find.text('Khách thử nghiệm'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Lưu lịch 12'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(repository.requests, hasLength(3));
      repository.requests[2].complete(snapshot());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(BookScreen), findsOneWidget);
      expect(find.text('Khách thử nghiệm'), findsOneWidget);
    },
  );
}

class _FakeBookingRepository implements BookingRepository {
  final requests = <Completer<BookingSnapshot>>[];

  @override
  Future<BookingSnapshot> load() {
    final request = Completer<BookingSnapshot>();
    requests.add(request);
    return request.future;
  }
}
