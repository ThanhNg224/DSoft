/// Only the data required by the booking list and calendar.
final class BookingSummary {
  const BookingSummary({
    this.id,
    this.name,
    this.phone,
    this.avatar,
    this.serviceName,
    this.status,
    this.epochSeconds,
  });

  final int? id;
  final String? name;
  final String? phone;
  final String? avatar;
  final String? serviceName;
  final int? status;
  final int? epochSeconds;
}

/// Uses the calendar's date fields and the device's existing local day.
int bookingDayKey(DateTime day) => day.year * 10000 + day.month * 100 + day.day;

final class BookingSnapshot {
  BookingSnapshot({
    required Iterable<BookingSummary> list,
    required Iterable<BookingSummary> calendar,
  })  : list = List<BookingSummary>.unmodifiable(list),
        _byDay = _indexCalendar(calendar);

  final List<BookingSummary> list;
  final Map<int, List<BookingSummary>> _byDay;

  List<BookingSummary> onDay(DateTime day) =>
      _byDay[bookingDayKey(day)] ?? const [];

  static Map<int, List<BookingSummary>> _indexCalendar(
    Iterable<BookingSummary> items,
  ) {
    final byDay = <int, List<BookingSummary>>{};
    for (final item in items) {
      final epochSeconds = item.epochSeconds;
      if (epochSeconds == null) continue;
      final day = DateTime.fromMillisecondsSinceEpoch(epochSeconds * 1000);
      byDay.putIfAbsent(bookingDayKey(day), () => []).add(item);
    }
    return Map<int, List<BookingSummary>>.unmodifiable(
      byDay.map((day, items) =>
          MapEntry(day, List<BookingSummary>.unmodifiable(items))),
    );
  }
}

enum BookingFailureKind { connection, timeout, server, unexpected }

final class BookingFailure implements Exception {
  const BookingFailure(this.kind);
  final BookingFailureKind kind;
}

abstract interface class BookingRepository {
  Future<BookingSnapshot> load();
}
