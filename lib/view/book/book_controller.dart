import 'package:spa_project/base_project/package.dart';
import 'package:spa_project/model/arguments/to_book_add_edit_model.dart';
import 'package:spa_project/view/book/bloc/book_bloc.dart';
import 'package:spa_project/view/book_add_edit/book_add_edit_screen.dart';

import '../book_detail/book_detail_screen.dart';

class BookController extends BaseController {
  BookController(super.context);

  @override
  void onInitState() {
    onGetMulti(true);
    super.onInitState();
  }

  Future<void> onGetMulti(bool withLoading) =>
      context.read<BookBloc>().load(reset: withLoading);

  Future<void> toAddEditBook({DateTime? time}) async {
    final result = await Navigator.pushNamed(
      context,
      BookAddEditScreen.router,
      arguments: ToBookAddEditModel(dateTime: time),
    );
    if (context.mounted && result == Result.isOk) await onGetMulti(false);
  }

  Future<void> toDetail(int? id, {BuildContext? sheetContext}) async {
    final result = await Navigator.pushNamed(
      context,
      BookDetailScreen.router,
      arguments: id,
    );
    if (context.mounted && result == Result.isOk) {
      if (sheetContext != null &&
          sheetContext.mounted &&
          ModalRoute.of(sheetContext)?.isCurrent == true) {
        Navigator.pop(sheetContext);
      }
      await onGetMulti(false);
    }
  }
}
