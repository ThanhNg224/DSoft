import 'package:flutter/material.dart';

enum ScreenStateEnum {
  error,
  loading,
  ok
}

/// State of screen wait screen [Loading], success screen [OK], error screen [Error]
/// Ex: setScreenState = screenStateError;
/// Ex: setScreenState = screenStateLoading;
/// Ex: setScreenState = screenStateOk;
mixin class ScreenState {
  final ValueNotifier<ScreenStateEnum> _screenState = ValueNotifier(ScreenStateEnum.ok);
  ScreenStateEnum screenStateLoading = ScreenStateEnum.loading;
  ScreenStateEnum screenStateOk = ScreenStateEnum.ok;
  ScreenStateEnum screenStateError = ScreenStateEnum.error;

  ScreenStateEnum get getScreenState => _screenState.value;

  set setScreenState(ScreenStateEnum event) => _screenState.value = event;

  bool get screenStateIsLoading => _screenState.value == screenStateLoading;

  bool get screenStateIsOK => _screenState.value == screenStateOk;

  bool get screenStateIsError => _screenState.value == screenStateError;

  ValueNotifier<ScreenStateEnum> get stateNotifier => _screenState;

  void disposeScreenState() => _screenState.dispose();
}


