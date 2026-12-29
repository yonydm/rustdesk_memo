import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/memosoft_design.dart';
import 'package:flutter_hbb/desktop/widgets/memosoft_incoming_home.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';

// Memosoft: whether this computer can receive connections, in the side bar of the full client.
// OnlineStatusWidget keeps stateGlobal.svcStatus up to date.

RxBool get _svcStopped => Get.find<RxBool>(tag: 'stop-service');

/// Next to the title of the ID and the password, which are what it is about.
class MsStatusLabel extends StatelessWidget {
  const MsStatusLabel({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    return Obx(() {
      final stopped = _svcStopped.value;
      final status = stateGlobal.svcStatus.value;
      final Color color;
      final String text;
      if (!stopped && status == SvcStatus.ready) {
        color = colors.success;
        text = 'ms_online';
      } else if (!stopped && status == SvcStatus.connecting) {
        color = colors.warning;
        text = 'Connecting...';
      } else {
        color = colors.danger;
        text = 'ms_offline';
      }
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 6),
          Text(translate(text),
              style: TextStyle(fontSize: 12, height: 16 / 12, color: color)),
        ],
      );
    });
  }
}

/// What to do when it cannot receive connections. Above the user, out of the scrolled content.
class MsStatusCard extends StatefulWidget {
  const MsStatusCard({Key? key}) : super(key: key);

  @override
  State<MsStatusCard> createState() => _MsStatusCardState();
}

class _MsStatusCardState extends State<MsStatusCard> {
  final _offline = false.obs;
  Timer? _timer;
  late final Worker _worker;

  @override
  void initState() {
    super.initState();
    _worker = ever(stateGlobal.svcStatus, _onStatus);
    _onStatus(stateGlobal.svcStatus.value);
  }

  @override
  void dispose() {
    _worker.dispose();
    _timer?.cancel();
    super.dispose();
  }

  // Without network the status can stay in connecting, so what counts is the time without being
  // ready. A short cut, or the start of the program, must not make the card come and go.
  void _onStatus(SvcStatus status) {
    if (status == SvcStatus.ready) {
      _timer?.cancel();
      _timer = null;
      _offline.value = false;
    } else {
      _timer ??=
          Timer(const Duration(seconds: 10), () => _offline.value = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final stopped = _svcStopped.value;
      if (!stopped && !_offline.value) return const Offstage();
      return MsIncomingCard(
        title: '',
        content: stopped ? 'Service is not running' : 'not_ready_status',
        btnText: stopped ? 'Start service' : '',
        onPressed: () => start_service(true),
        marginTop: 8,
        warning: true,
      );
    });
  }
}
