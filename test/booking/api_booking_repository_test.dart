import 'package:flutter_test/flutter_test.dart';
import 'package:spa_project/base_project/api/exception.dart';
import 'package:spa_project/features/booking/data/api_booking_repository.dart';
import 'package:spa_project/features/booking/domain/booking_repository.dart';
import 'package:spa_project/model/request/req_list_book.dart';
import 'package:spa_project/model/request/req_list_book_calendar.dart';
import 'package:spa_project/model/response/model_list_book.dart' as list_api;
import 'package:spa_project/model/response/model_list_book_calendar.dart'
    as calendar_api;
import 'package:spa_project/repository/repository_part.dart';

void main() {
  test(
    'maps both unchanged page-1 API contracts to the booking view',
    () async {
      final api = _ApiStub();
      final snapshot = await ApiBookingRepository(api).load();
      expect(api.listPage, 1);
      expect(api.calendarPage, 1);
      expect(snapshot.list.single.id, 14);
      expect(snapshot.list.single.serviceName, 'Sample list service');
      expect(
        snapshot.onDay(DateTime(2026, 1, 18)).single.serviceName,
        'Sample calendar service',
      );
    },
  );

  test(
    'preserves typed transport failure instead of returning partial data',
    () async {
      final api = _ApiStub(failCalendar: true);
      await expectLater(
        ApiBookingRepository(api).load(),
        throwsA(
          isA<BookingFailure>().having(
            (it) => it.kind,
            'kind',
            BookingFailureKind.timeout,
          ),
        ),
      );
    },
  );
}

class _ApiStub implements Repository {
  _ApiStub({this.failCalendar = false});

  final bool failCalendar;
  int? listPage;
  int? calendarPage;

  @override
  Future<Result<list_api.ModelListBook>> listBookAPI(
    ReqListBook request,
  ) async {
    listPage = request.toJson()['page'] as int?;
    return Success(
      list_api.ModelListBook.fromJson({
        'code': Result.isOk,
        'data': [
          {
            'id': 14,
            'service': {'name': 'Sample list service'},
          },
        ],
      }),
    );
  }

  @override
  Future<Result<calendar_api.ModelListBookCalendar>> listBookCalendarAPI(
    ReqListBookCalendar request,
  ) async {
    calendarPage = request.toJson()['page'] as int?;
    if (failCalendar) return const Failure(Result.isTimeOut);
    return Success(
      calendar_api.ModelListBookCalendar.fromJson({
        'code': Result.isOk,
        'data': [
          {
            'id': 14,
            'time_book':
                DateTime(2026, 1, 18, 12).millisecondsSinceEpoch ~/ 1000,
            'Services': {'name': 'Sample calendar service'},
          },
        ],
      }),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
