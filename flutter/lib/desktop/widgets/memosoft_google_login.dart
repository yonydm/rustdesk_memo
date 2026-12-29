import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/memosoft_design.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/user_model.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

const _kGoogle = 'google';

/// Memosoft: login with Google of the login pane. The browser part is done by
/// src/hbbs_http/account/google.rs, which is asked for the result every second.
class MsGoogleLogin {
  /// Login in progress, shared with the user and password form.
  final RxString curOP;
  final available = false.obs;
  final error = ''.obs;
  final url = ''.obs;
  Timer? _timer;
  bool _querying = false;
  bool _disposed = false;

  MsGoogleLogin(this.curOP);

  Future<void> load() async {
    // The computer may have no network yet when the program starts
    while (!_disposed) {
      try {
        final options = await UserModel.queryOidcLoginOptions();
        available.value = options.any((e) => e['name'] == _kGoogle);
        return;
      } catch (e) {
        debugPrint('Failed to query the login options: $e');
      }
      await Future.delayed(const Duration(seconds: 5));
    }
  }

  Future<void> start() async {
    if (curOP.value.isNotEmpty) return;
    curOP.value = _kGoogle;
    error.value = url.value = '';
    try {
      await bind.mainAccountAuth(op: _kGoogle, rememberMe: true);
    } catch (e) {
      debugPrint('Failed to start the Google login: $e');
      _finish('ms_google_failed_tip');
      return;
    }
    if (_disposed || curOP.value != _kGoogle) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _query());
    _query();
  }

  void cancel() {
    if (curOP.value != _kGoogle) return;
    _finish('');
    bind.mainAccountAuthCancel();
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    if (curOP.value == _kGoogle) bind.mainAccountAuthCancel();
  }

  void _finish(String msg) {
    _timer?.cancel();
    curOP.value = url.value = '';
    error.value = msg;
  }

  Future<void> _query() async {
    if (_querying) return;
    _querying = true;
    final timer = _timer;
    try {
      final result = jsonDecode(await bind.mainAccountAuthResult());
      if (timer?.isActive != true) return;
      final authBody = result['auth_body'];
      final String failed = result['failed_msg'] ?? '';
      final String authUrl = result['url'] ?? '';
      if (authBody != null) {
        // The token is already stored in the rust side
        _finish('');
        gFFI.userModel.getLoginResponseFromAuthBody(authBody);
        await UserModel.updateOtherModels();
      } else if (failed.isNotEmpty) {
        _finish(failed);
      } else if (authUrl.isNotEmpty && url.value.isEmpty) {
        url.value = authUrl;
        await launchUrl(Uri.parse(authUrl),
            mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('Google login: $e');
    } finally {
      _querying = false;
    }
  }
}

class MsGoogleLoginButton extends StatelessWidget {
  final MsGoogleLogin login;
  final bool enabled;

  const MsGoogleLoginButton(
      {Key? key, required this.login, required this.enabled})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    final line = Expanded(child: Divider(height: 1, color: colors.line));
    return Obx(() {
      if (!login.available.value) return const Offstage();
      final waiting = login.curOP.value == _kGoogle;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 16),
          Row(children: [
            line,
            Text(translate('or'),
                    style: TextStyle(fontSize: 13, color: colors.muted))
                .marginSymmetric(horizontal: 12),
            line,
          ]),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: waiting
                ? login.cancel
                : enabled && login.curOP.value.isEmpty
                    ? login.start
                    : null,
            child: waiting
                ? Text(translate('Cancel'))
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SvgPicture.asset('assets/auth-google.svg', width: 18),
                      const SizedBox(width: 10),
                      Text(translate('Continue with {Google}')),
                    ],
                  ),
          ),
        ],
      );
    });
  }
}

/// What goes under the button: the error, or how to go on in the browser. Kept short because the
/// form only stays still while this fits in the free space below it.
class MsGoogleLoginMessage extends StatelessWidget {
  final MsGoogleLogin login;

  const MsGoogleLoginMessage({Key? key, required this.login}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    const style = TextStyle(fontSize: 12, height: 16 / 12);
    return Obx(() {
      final waiting = login.curOP.value == _kGoogle;
      final url = login.url.value;
      final error = login.error.value;
      if (!waiting && error.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 4),
        child: waiting
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(translate('ms_google_waiting_tip'),
                      style: style.copyWith(color: colors.muted)),
                  if (url.isNotEmpty)
                    Tooltip(
                      message: translate('Copy to clipboard'),
                      child: InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: url));
                          showToast(translate('Copied'));
                        },
                        child: Text(
                          url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style.copyWith(
                              color: colors.muted,
                              decoration: TextDecoration.underline),
                        ).marginSymmetric(vertical: 6),
                      ),
                    ),
                ],
              )
            : Text(translate(error),
                style: style.copyWith(color: colors.danger)),
      );
    });
  }
}
