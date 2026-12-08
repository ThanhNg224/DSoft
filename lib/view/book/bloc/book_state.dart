part of 'book_bloc.dart';

class BookState {
  const BookState({
    required this.focusedDay,
    required this.selectedDay,
    this.isShowViewTypeList = false,
    this.snapshot,
    this.failure,
    this.isLoading = true,
  });

  factory BookState.initial(DateTime today) =>
      BookState(focusedDay: today, selectedDay: today);

  final DateTime focusedDay;
  final DateTime selectedDay;
  final bool isShowViewTypeList;
  final BookingSnapshot? snapshot;
  final BookingFailureKind? failure;
  final bool isLoading;

  List<BookingSummary> get listBook => snapshot?.list ?? const [];
  List<BookingSummary> onDay(DateTime day) => snapshot?.onDay(day) ?? const [];

  BookState loading({required bool reset}) => BookState(
    focusedDay: focusedDay,
    selectedDay: selectedDay,
    isShowViewTypeList: isShowViewTypeList,
    snapshot: reset ? null : snapshot,
  );

  BookState loaded(BookingSnapshot result) => BookState(
    focusedDay: focusedDay,
    selectedDay: selectedDay,
    isShowViewTypeList: isShowViewTypeList,
    snapshot: result,
    isLoading: false,
  );

  BookState failed(BookingFailureKind kind) => BookState(
    focusedDay: focusedDay,
    selectedDay: selectedDay,
    isShowViewTypeList: isShowViewTypeList,
    snapshot: snapshot,
    failure: kind,
    isLoading: false,
  );

  BookState withView(bool isList) => BookState(
    focusedDay: focusedDay,
    selectedDay: selectedDay,
    isShowViewTypeList: isList,
    snapshot: snapshot,
    failure: failure,
    isLoading: isLoading,
  );

  BookState withDay(DateTime selected, DateTime focused) => BookState(
    focusedDay: focused,
    selectedDay: selected,
    isShowViewTypeList: isShowViewTypeList,
    snapshot: snapshot,
    failure: failure,
    isLoading: isLoading,
  );
}
