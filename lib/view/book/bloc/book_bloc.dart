import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spa_project/features/booking/domain/booking_repository.dart';

part 'book_state.dart';

class BookBloc extends Cubit<BookState> {
  BookBloc(this._repository, {DateTime? today})
    : super(BookState.initial(today ?? DateTime.now()));

  final BookingRepository _repository;
  int _generation = 0;

  /// Silent refresh retains earlier data; a shop change clears it immediately.
  Future<void> load({required bool reset}) async {
    final generation = ++_generation;
    emit(state.loading(reset: reset));
    try {
      final snapshot = await _repository.load();
      if (!isClosed && generation == _generation) {
        emit(state.loaded(snapshot));
      }
    } catch (failure) {
      if (!isClosed && generation == _generation) {
        final kind =
            failure is BookingFailure
                ? failure.kind
                : BookingFailureKind.unexpected;
        emit(state.failed(kind));
      }
    }
  }

  void toggleView() => emit(state.withView(!state.isShowViewTypeList));

  void selectDay(DateTime selectedDay, DateTime focusedDay) =>
      emit(state.withDay(selectedDay, focusedDay));

  void focusDay(DateTime focusedDay) =>
      emit(state.withDay(state.selectedDay, focusedDay));
}
