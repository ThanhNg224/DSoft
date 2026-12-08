import 'package:spa_project/base_project/api/exception.dart';
import 'package:spa_project/model/request/req_list_book.dart';
import 'package:spa_project/model/request/req_list_book_calendar.dart';
import 'package:spa_project/model/response/model_list_book.dart' as list_api;
import 'package:spa_project/model/response/model_list_book_calendar.dart'
    as calendar_api;
import 'package:spa_project/repository/repository_part.dart';

import '../domain/booking_repository.dart';

/// The two legacy request schemas and authentication contracts stay unchanged.
final class ApiBookingRepository implements BookingRepository {
  ApiBookingRepository(this._api);

  final Repository _api;

  @override
  Future<BookingSnapshot> load() async {
    try {
      final results = await Future.wait([_loadList(), _loadCalendar()]);
      return BookingSnapshot(list: results[0], calendar: results[1]);
    } on BookingFailure {
      rethrow;
    } catch (_) {
      throw const BookingFailure(BookingFailureKind.unexpected);
    }
  }

  Future<List<BookingSummary>> _loadList() async {
    final response = await _api.listBookAPI(ReqListBook(page: 1));
    return switch (response) {
      Success<list_api.ModelListBook>(:final value)
          when value.code == Result.isOk =>
        [
          for (final item in value.data ?? <list_api.Data>[])
            BookingSummary(
              id: item.id,
              name: item.name,
              phone: item.phone,
              avatar: item.avatar,
              serviceName: item.service?.name,
              status: item.status,
              epochSeconds: item.timeBook,
            ),
        ],
      Failure<list_api.ModelListBook>(:final errorCode) =>
        throw BookingFailure(_kind(errorCode)),
      _ => throw const BookingFailure(BookingFailureKind.unexpected),
    };
  }

  Future<List<BookingSummary>> _loadCalendar() async {
    final response = await _api.listBookCalendarAPI(
      ReqListBookCalendar(page: 1),
    );
    return switch (response) {
      Success<calendar_api.ModelListBookCalendar>(:final value)
          when value.code == Result.isOk =>
        [
          for (final item in value.data ?? <calendar_api.Data>[])
            BookingSummary(
              id: item.id,
              name: item.name,
              serviceName: item.services?.name,
              status: item.status,
              epochSeconds: item.timeBook,
            ),
        ],
      Failure<calendar_api.ModelListBookCalendar>(:final errorCode) =>
        throw BookingFailure(_kind(errorCode)),
      _ => throw const BookingFailure(BookingFailureKind.unexpected),
    };
  }

  static BookingFailureKind _kind(int code) => switch (code) {
    Result.isNotConnect => BookingFailureKind.connection,
    Result.isTimeOut => BookingFailureKind.timeout,
    Result.isDueServer || Result.isHttp => BookingFailureKind.server,
    _ => BookingFailureKind.unexpected,
  };
}
