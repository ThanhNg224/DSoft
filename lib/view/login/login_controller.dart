import 'dart:async';
import 'dart:convert';

import 'package:spa_project/base_project/package.dart';
import 'package:spa_project/features/session/domain/session.dart';
import 'package:spa_project/model/response/model_list_spa.dart';
import 'package:spa_project/view/chose_spa/chose_spa_controller.dart';
import 'package:spa_project/view/chose_spa/chose_spa_screen.dart';
import 'package:spa_project/view/login/bloc/login_bloc.dart';
import 'package:spa_project/view/multi_view/multi_view_screen.dart';

class LoginController extends BaseController {
  LoginController(
    super.context, {
    required SessionStore session,
    required SignInRepository signIn,
    required Future<Result<ModelListSpa>> Function() loadWorkspaces,
  }) : _session = session,
       _signIn = signIn,
       _loadWorkspaces = loadWorkspaces;

  final SessionStore _session;
  final SignInRepository _signIn;
  final Future<Result<ModelListSpa>> Function() _loadWorkspaces;
  late final cNumber = TextEditingController(text: _session.rememberedPhone);
  TextEditingController cPassWork = TextEditingController();
  Timer? timer;
  bool _submitting = false;

  late OnShowPassWord onShowPassWord = OnShowPassWord(this);
  late MonitorScroll monitorScroll = MonitorScroll(this);
  final ScrollController scrollLoginController = ScrollController();

  @override
  void onInitState() {
    Utilities.removeSplash();
    monitorScroll.initListener();
    _initStateRememberMe();
    super.onInitState();
  }

  @override
  void onDispose() {
    timer?.cancel();
    cNumber.dispose();
    cPassWork.dispose();
    scrollLoginController.dispose();
    super.onDispose();
  }

  void _initStateRememberMe() {
    if (_session.rememberedPhone.isNotEmpty) {
      context.read<LoginBloc>().add(RememberMeLoginEvent(true));
    }
  }

  bool _validate(String useName, String password) {
    String vaNumber = useName.isEmpty ? "Vui lòng nhập số điện thoại" : "";
    String vaPass = password.isEmpty ? "Vui lòng nhập mật khẩu" : "";
    onTriggerEvent<LoginBloc>().add(
      SetValidateEvent(validateNum: vaNumber, validatePass: vaPass),
    );
    return vaNumber.isNotEmpty || vaPass.isNotEmpty;
  }

  Future<void> onLogin(String phone, String password) async {
    if (_submitting || _validate(phone, password)) return;
    _submitting = true;
    final bloc = context.read<LoginBloc>();
    final remember = bloc.state.rememberMe;
    bloc.add(LoginSubmittingChanged(true));
    SignInResult outcome;
    try {
      outcome = await _signIn.signIn(phone: phone, password: password);
    } catch (_) {
      outcome = const SignInFailed(SignInFailureKind.unavailable);
    }
    try {
      if (!context.mounted) return;
      switch (outcome) {
        case SignedIn(:final token):
          await _completeSignIn(token, remember ? phone : '');
        case SignInFailed(:final kind, :final transportCode):
          if (transportCode != null) {
            popup(content: Utilities.errorCodeWidget(transportCode));
            return;
          }
          final message = switch (kind) {
            SignInFailureKind.invalidCredentials =>
              'Thông tin tài khoản không chính xác',
            SignInFailureKind.inactive => 'Tài khoản chưa được kích hoạt',
            SignInFailureKind.missingSession =>
              'Không thể tạo phiên đăng nhập. Vui lòng thử lại.',
            SignInFailureKind.unavailable =>
              'Không thể đăng nhập. Vui lòng thử lại.',
          };
          popup(content: Utilities.errorMesWidget(message));
      }
    } finally {
      _submitting = false;
      if (!bloc.isClosed) bloc.add(LoginSubmittingChanged(false));
    }
  }

  Future<void> _completeSignIn(String token, String rememberedPhone) async {
    Utilities.dismissKeyboard();
    _session.saveToken(token);
    _session.rememberPhone(rememberedPhone);
    final moreThanOne = await _fetchWorkspaces();
    if (!context.mounted) return;
    if (!_session.hasWorkspace && moreThanOne) {
      pushReplacementNamed(
        ChoseSpaScreen.router,
        args: ChoseSpaController.fromLogin,
      );
    } else {
      pushReplacementNamed(MultiViewScreen.router);
    }
    successSnackBar(message: 'Đăng nhập thành công');
  }

  Future<bool> _fetchWorkspaces() async {
    Result<ModelListSpa>? response;
    try {
      response = await _loadWorkspaces();
    } catch (_) {
      // The chosen workspace, if any, remains usable when loading fails.
    }
    if (!context.mounted) return false;
    if (response case Success<ModelListSpa>(
      :final value,
    ) when value.code == Result.isOk) {
      final workspaces = value.data ?? [];
      onSaveListSpa(listSpa: workspaces);
      if (workspaces.length == 1) {
        _session.selectWorkspace(jsonEncode(workspaces.single));
      }
      return workspaces.length != 1;
    }
    warningSnackBar(message: 'Không thể lấy được danh sách cơ sở kinh doanh');
    return false;
  }
}

class OnShowPassWord {
  final LoginController _internal;
  OnShowPassWord(this._internal);

  void perform(bool value) {
    value = !value;
    _internal.context.read<LoginBloc>().add(OnShowPassWorkEvent(value));
  }
}

class MonitorScroll {
  final LoginController _internal;
  MonitorScroll(this._internal);

  void initListener() {
    bool isScrolling = false;
    bool lastState = false;
    _internal.scrollLoginController.addListener(() {
      if (!_internal.scrollLoginController.hasClients) return;
      isScrolling = true;
      if (isScrolling != lastState) {
        _internal.context.read<LoginBloc>().add(SetScrollingEvent(isScrolling));
        lastState = isScrolling;
      }
      _internal.timer?.cancel();
      _internal.timer = Timer(const Duration(milliseconds: 200), () {
        isScrolling = false;
        if (isScrolling != lastState) {
          _internal.context.read<LoginBloc>().add(
            SetScrollingEvent(isScrolling),
          );
          lastState = isScrolling;
        }
      });
    });
  }
}
