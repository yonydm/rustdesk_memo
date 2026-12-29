import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/hbbs/hbbs.dart';
import 'package:flutter_hbb/common/widgets/login.dart';
import 'package:flutter_hbb/common/widgets/memosoft_design.dart';
import 'package:flutter_hbb/desktop/widgets/memosoft_google_login.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/user_model.dart';
import 'package:get/get.dart';

/// Memosoft: right pane of the home window while nobody is logged in. Connecting to other
/// computers requires an account (Client::_start enforces it too); receiving does not.
class MsLoginPane extends StatefulWidget {
  const MsLoginPane({Key? key}) : super(key: key);

  @override
  State<MsLoginPane> createState() => _MsLoginPaneState();
}

class _MsLoginPaneState extends State<MsLoginPane> {
  final _username =
      TextEditingController(text: UserModel.getLocalUserInfo()?['name'] ?? '');
  final _password = TextEditingController();
  final _userFocusNode = FocusNode();
  final _curOP = ''.obs;
  String? _usernameMsg;
  String? _passwordMsg;
  bool _isInProgress = false;
  late final _google = MsGoogleLogin(_curOP);

  @override
  void initState() {
    super.initState();
    _username.addListener(_clearMessages);
    _password.addListener(_clearMessages);
    _google.load();
  }

  @override
  void dispose() {
    _google.dispose();
    _username.dispose();
    _password.dispose();
    _userFocusNode.dispose();
    super.dispose();
  }

  void _clearMessages() {
    if (_usernameMsg != null || _passwordMsg != null) {
      setState(() => _usernameMsg = _passwordMsg = null);
    }
  }

  Future<void> _login() async {
    if (_isInProgress || _curOP.value.isNotEmpty) return;
    if (_username.text.trim().isEmpty) {
      setState(() => _usernameMsg = translate('Username missed'));
      return;
    }
    if (_password.text.isEmpty) {
      setState(() => _passwordMsg = translate('Password missed'));
      return;
    }
    setState(() => _isInProgress = true);
    String? error;
    try {
      // Without an api-server the client falls back to rustdesk.com: never send it the password.
      final host = Uri.parse(await bind.mainGetApiServer()).host;
      if (host.isEmpty || host.endsWith('rustdesk.com')) {
        throw RequestException(0, 'ms_no_api_server_tip');
      }
      final resp = await gFFI.userModel.login(LoginRequest(
          username: _username.text.trim(),
          password: _password.text,
          id: await bind.mainGetMyId(),
          uuid: await bind.mainGetUuid(),
          autoLogin: true,
          type: HttpType.kAuthReqTypeAccount));
      if (resp.type != HttpType.kAuthResTypeToken ||
          resp.access_token == null ||
          resp.user == null) {
        throw RequestException(0, 'Failed, bad response from server');
      }
      // login() has already set the user name, so this pane may be gone by now.
      await bind.mainSetLocalOption(
          key: 'access_token', value: resp.access_token!);
      await bind.mainSetLocalOption(
          key: 'user_info', value: jsonEncode(resp.user));
      await UserModel.updateOtherModels();
    } on RequestException catch (e) {
      error = translate(e.cause.isEmpty ? 'network_error_tip' : e.cause);
    } catch (e) {
      debugPrint('Memosoft login failed: $e');
      error = translate('network_error_tip');
    }
    if (!mounted) return;
    setState(() {
      _isInProgress = false;
      _passwordMsg = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: _FormWithMessage(
          minHeight: constraints.maxHeight,
          message: MsGoogleLoginMessage(login: _google),
          form: Focus(
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent &&
                  (event.logicalKey == LogicalKeyboardKey.enter ||
                      event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
                _login();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MsPageTitle(translate('Login')),
                const SizedBox(height: 8),
                Text(
                  translate('ms_login_required_tip'),
                  style: TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      color: MsColors.of(context).muted),
                ),
                const SizedBox(height: 16),
                LoginWidgetUserPass(
                  username: _username,
                  pass: _password,
                  usernameMsg: _usernameMsg,
                  passMsg: _passwordMsg,
                  isInProgress: _isInProgress,
                  curOP: _curOP,
                  onLogin: _login,
                  userFocusNode: _userFocusNode,
                ),
                MsGoogleLoginButton(login: _google, enabled: !_isInProgress),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The form in the middle of the pane and the message under it. The message only moves the form up
/// when it does not fit below, and the pane only scrolls when both do not fit.
class _FormWithMessage extends MultiChildRenderObjectWidget {
  final double minHeight;

  _FormWithMessage(
      {required this.minHeight, required Widget form, required Widget message})
      : super(children: [form, message]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFormWithMessage(minHeight);

  @override
  void updateRenderObject(
          BuildContext context, _RenderFormWithMessage renderObject) =>
      renderObject.minHeight = minHeight;
}

class _FormParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderFormWithMessage extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FormParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FormParentData> {
  static const _margin = 24.0;
  static const _maxWidth = 320.0;

  double _minHeight;

  _RenderFormWithMessage(this._minHeight);

  set minHeight(double value) {
    if (value == _minHeight) return;
    _minHeight = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FormParentData) {
      child.parentData = _FormParentData();
    }
  }

  @override
  void performLayout() {
    final form = firstChild!;
    final message = lastChild!;
    final width = constraints.maxWidth;
    final inner = BoxConstraints.tightFor(
        width: (width - _margin * 2).clamp(0.0, _maxWidth));
    form.layout(inner, parentUsesSize: true);
    message.layout(inner, parentUsesSize: true);
    final formHeight = form.size.height;
    final below = max(_margin, message.size.height);
    final height = max(_minHeight, _margin + formHeight + below);
    final top = min((height - formHeight) / 2, height - formHeight - below);
    final left = (width - inner.maxWidth) / 2;
    (form.parentData as _FormParentData).offset = Offset(left, top);
    (message.parentData as _FormParentData).offset =
        Offset(left, top + formHeight);
    size = Size(width, height);
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
