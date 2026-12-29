// main window right pane

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/widgets/popup_menu.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher_string.dart';
import 'package:window_manager/window_manager.dart';
import 'package:flutter_hbb/models/peer_model.dart';

import 'package:flutter_hbb/desktop/widgets/memosoft_status.dart';
import '../../common.dart';
import '../../common/formatter/id_formatter.dart';
import '../../common/widgets/memosoft_design.dart';
import '../../common/widgets/peer_tab_page.dart';
import '../../common/widgets/autocomplete.dart';
import '../../models/platform_model.dart';
import '../../desktop/widgets/material_mod_popup_menu.dart' as mod_menu;

class OnlineStatusWidget extends StatefulWidget {
  const OnlineStatusWidget({Key? key, this.onSvcStatusChanged})
      : super(key: key);

  final VoidCallback? onSvcStatusChanged;

  @override
  State<OnlineStatusWidget> createState() => _OnlineStatusWidgetState();
}

/// State for the connection page.
class _OnlineStatusWidgetState extends State<OnlineStatusWidget> {
  final _svcStopped = Get.find<RxBool>(tag: 'stop-service');
  final _svcIsUsingPublicServer = true.obs;
  Timer? _updateTimer;

  double get em => 12.0;
  double? get height => bind.isIncomingOnly() ? null : em * 3;

  void onUsePublicServerGuide() {
    const url = "https://rustdesk.com/pricing";
    canLaunchUrlString(url).then((can) {
      if (can) {
        launchUrlString(url);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _updateTimer = periodic_immediate(Duration(seconds: 1), () async {
      updateStatus();
    });
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isIncomingOnly = bind.isIncomingOnly();
    // Memosoft: in the full client it is a label next to the title of the side bar
    if (!isIncomingOnly) return const MsStatusLabel();
    startServiceWidget() => Offstage(
          offstage: !_svcStopped.value,
          child: InkWell(
                  onTap: () async {
                    await start_service(true);
                  },
                  child: Text(translate("Start service"),
                      style: TextStyle(
                          decoration: TextDecoration.underline, fontSize: em)))
              .marginOnly(left: em),
        );

    setupServerWidget() => Flexible(
          child: Offstage(
            offstage: !(!_svcStopped.value &&
                stateGlobal.svcStatus.value == SvcStatus.ready &&
                _svcIsUsingPublicServer.value),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(', ', style: TextStyle(fontSize: em)),
                Flexible(
                  child: InkWell(
                    onTap: onUsePublicServerGuide,
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            translate('setup_server_tip'),
                            style: TextStyle(
                                decoration: TextDecoration.underline,
                                fontSize: em),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              ],
            ),
          ),
        );

    final colors = MsColors.of(context);
    basicWidget() => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              height: 8,
              width: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _svcStopped.value ||
                        stateGlobal.svcStatus.value == SvcStatus.connecting
                    ? colors.warning
                    : (stateGlobal.svcStatus.value == SvcStatus.ready
                        ? colors.success
                        : colors.danger),
              ),
            ).marginOnly(right: 8),
            Flexible(child: _buildConnStatusMsg()),
            // stop
            if (!isIncomingOnly) startServiceWidget(),
            // ready && public
            // No need to show the guide if is custom client.
            if (!isIncomingOnly) setupServerWidget(),
          ],
        );

    return Container(
      height: height,
      child: Obx(() => isIncomingOnly
          ? Column(
              children: [
                basicWidget(),
                startServiceWidget().marginOnly(top: 2.0),
              ],
            )
          : basicWidget()),
    ).paddingSymmetric(
        horizontal: isIncomingOnly ? 24 : 0, vertical: isIncomingOnly ? 12 : 0);
  }

  _buildConnStatusMsg() {
    widget.onSvcStatusChanged?.call();
    return Text(
      _svcStopped.value
          ? translate("Service is not running")
          : stateGlobal.svcStatus.value == SvcStatus.connecting
              ? translate("connecting_status")
              : stateGlobal.svcStatus.value == SvcStatus.notReady
                  ? translate("not_ready_status")
                  : translate('Ready'),
      style: TextStyle(fontSize: em, color: MsColors.of(context).mutedFrame),
    );
  }

  updateStatus() async {
    final status =
        jsonDecode(await bind.mainGetConnectStatus()) as Map<String, dynamic>;
    final statusNum = status['status_num'] as int;
    if (statusNum == 0) {
      stateGlobal.svcStatus.value = SvcStatus.connecting;
    } else if (statusNum == -1) {
      stateGlobal.svcStatus.value = SvcStatus.notReady;
    } else if (statusNum == 1) {
      stateGlobal.svcStatus.value = SvcStatus.ready;
    } else {
      stateGlobal.svcStatus.value = SvcStatus.notReady;
    }
    _svcIsUsingPublicServer.value = await bind.mainIsUsingPublicServer();
    try {
      stateGlobal.videoConnCount.value = status['video_conn_count'] as int;
    } catch (_) {}
  }
}

/// Connection page for connecting to a remote peer.
class ConnectionPage extends StatefulWidget {
  const ConnectionPage({Key? key}) : super(key: key);

  @override
  State<ConnectionPage> createState() => _ConnectionPageState();
}

/// State for the connection page.
class _ConnectionPageState extends State<ConnectionPage>
    with SingleTickerProviderStateMixin, WindowListener {
  /// Controller for the id input bar.
  final _idController = IDTextEditingController();

  final RxBool _idInputFocused = false.obs;
  final FocusNode _idFocusNode = FocusNode();
  final TextEditingController _idEditingController = TextEditingController();

  String selectedConnectionType = 'Connect';

  bool isWindowMinimized = false;

  final AllPeersLoader _allPeersLoader = AllPeersLoader();

  // https://github.com/flutter/flutter/issues/157244
  Iterable<Peer> _autocompleteOpts = [];

  final _menuOpen = false.obs;

  @override
  void initState() {
    super.initState();
    _allPeersLoader.init(setState);
    _idFocusNode.addListener(onFocusChanged);
    if (_idController.text.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final lastRemoteId = await bind.mainGetLastRemoteId();
        if (lastRemoteId != _idController.id) {
          setState(() {
            _idController.id = lastRemoteId;
          });
        }
      });
    }
    Get.put<TextEditingController>(_idEditingController);
    Get.put<IDTextEditingController>(_idController);
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    _idController.dispose();
    windowManager.removeListener(this);
    _allPeersLoader.clear();
    _idFocusNode.removeListener(onFocusChanged);
    _idFocusNode.dispose();
    _idEditingController.dispose();
    if (Get.isRegistered<IDTextEditingController>()) {
      Get.delete<IDTextEditingController>();
    }
    if (Get.isRegistered<TextEditingController>()) {
      Get.delete<TextEditingController>();
    }
    super.dispose();
  }

  @override
  void onWindowEvent(String eventName) {
    super.onWindowEvent(eventName);
    if (eventName == 'minimize') {
      isWindowMinimized = true;
    } else if (eventName == 'maximize' || eventName == 'restore') {
      if (isWindowMinimized && isWindows) {
        // windows can't update when minimized.
        Get.forceAppUpdate();
      }
      isWindowMinimized = false;
    }
  }

  @override
  void onWindowEnterFullScreen() {
    // Remove edge border by setting the value to zero.
    stateGlobal.resizeEdgeSize.value = 0;
  }

  @override
  void onWindowLeaveFullScreen() {
    // Restore edge border to default edge size.
    stateGlobal.resizeEdgeSize.value = stateGlobal.isMaximized.isTrue
        ? kMaximizeEdgeSize
        : windowResizeEdgeSize;
  }

  @override
  void onWindowClose() {
    super.onWindowClose();
    bind.mainOnMainWindowClose();
  }

  void onFocusChanged() {
    _idInputFocused.value = _idFocusNode.hasFocus;
    if (_idFocusNode.hasFocus) {
      if (_allPeersLoader.needLoad) {
        _allPeersLoader.getAllPeers();
      }

      final textLength = _idEditingController.value.text.length;
      // Select all to facilitate removing text, just following the behavior of address input of chrome.
      _idEditingController.selection =
          TextSelection(baseOffset: 0, extentOffset: textLength);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Memosoft: the status bar is in the footer of the frame
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildRemoteIDTextField(context).paddingOnly(right: 12),
        const Divider(height: 1).marginOnly(top: 24, bottom: 16, right: 12),
        Expanded(child: PeerTabPage()),
      ],
    ).paddingOnly(left: 24, right: 12, top: 24);
  }

  /// Callback for the connect button.
  /// Connects to the selected peer.
  void onConnect(
      {bool isFileTransfer = false,
      bool isViewCamera = false,
      bool isTerminal = false,
      bool isTcpTunneling = false}) {
    var id = _idController.id;
    connect(context, id,
        isFileTransfer: isFileTransfer,
        isViewCamera: isViewCamera,
        isTerminal: isTerminal,
        isTcpTunneling: isTcpTunneling);
  }

  MenuEntrySubMenu<String> _requestApprovalMenu(BuildContext context) {
    MenuEntryButton<String> action(String title,
            {bool isFileTransfer = false,
            bool isViewCamera = false,
            bool isTerminal = false,
            bool isTcpTunneling = false}) =>
        MenuEntryButton<String>(
          childBuilder: (style) => Text(translate(title), style: style),
          proc: () => connect(context, _idController.id,
              loginMethod: 'request-approval',
              isFileTransfer: isFileTransfer,
              isViewCamera: isViewCamera,
              isTerminal: isTerminal,
              isTcpTunneling: isTcpTunneling),
          padding: EdgeInsets.symmetric(horizontal: kDesktopMenuPadding.left),
          dismissOnClicked: true,
        );

    return MenuEntrySubMenu<String>(
      text: translate('Request approval'),
      dismissParentOnCanceled: true,
      padding: EdgeInsets.symmetric(horizontal: kDesktopMenuPadding.left),
      arrowScale: MenuConfig.iconScale,
      entries: [
        action('Connect'),
        action('Transfer file', isFileTransfer: true),
        if (!isViewCameraMenuHidden()) action('View camera', isViewCamera: true),
        if (!isTerminalMenuHidden())
          action('${translate('Terminal')} (beta)', isTerminal: true),
        if (isDesktop && !isTcpTunnelingMenuHidden())
          action('TCP tunneling', isTcpTunneling: true),
      ],
    );
  }

  /// UI for the remote ID TextField.
  /// Search for a peer.
  Widget _buildRemoteIDTextField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(child: MsPageTitle(translate('Control Remote Desktop'))),
            const SizedBox(width: 8),
            Tooltip(
              message: translate('id_input_tip'),
              child: Icon(MsIcons.info,
                  size: 16, color: MsColors.of(context).muted),
            ),
          ],
        ).marginOnly(bottom: 16),
        Row(
          children: [
            Flexible(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: RawAutocomplete<Peer>(
                      optionsBuilder: (TextEditingValue textEditingValue) {
                        if (textEditingValue.text == '') {
                          _autocompleteOpts = const Iterable<Peer>.empty();
                        } else if (_allPeersLoader.peers.isEmpty &&
                            !_allPeersLoader.isPeersLoaded) {
                          Peer emptyPeer = Peer(
                            id: '',
                            username: '',
                            hostname: '',
                            alias: '',
                            platform: '',
                            tags: [],
                            hash: '',
                            password: '',
                            forceAlwaysRelay: false,
                            rdpPort: '',
                            rdpUsername: '',
                            loginName: '',
                            device_group_name: '',
                            note: '',
                          );
                          _autocompleteOpts = [emptyPeer];
                        } else {
                          String textWithoutSpaces =
                              textEditingValue.text.replaceAll(" ", "");
                          if (int.tryParse(textWithoutSpaces) != null) {
                            textEditingValue = TextEditingValue(
                              text: textWithoutSpaces,
                              selection: textEditingValue.selection,
                            );
                          }
                          String textToFind =
                              textEditingValue.text.toLowerCase();
                          _autocompleteOpts = _allPeersLoader.peers
                              .where((peer) =>
                                  peer.id.toLowerCase().contains(textToFind) ||
                                  peer.username
                                      .toLowerCase()
                                      .contains(textToFind) ||
                                  peer.hostname
                                      .toLowerCase()
                                      .contains(textToFind) ||
                                  peer.alias.toLowerCase().contains(textToFind))
                              .toList();
                          _allPeersLoader.queryOnlines(_autocompleteOpts);
                        }
                        return _autocompleteOpts;
                      },
                      focusNode: _idFocusNode,
                      textEditingController: _idEditingController,
                      fieldViewBuilder: (
                        BuildContext context,
                        TextEditingController fieldTextEditingController,
                        FocusNode fieldFocusNode,
                        VoidCallback onFieldSubmitted,
                      ) {
                        updateTextAndPreserveSelection(
                            fieldTextEditingController, _idController.text);
                        return Obx(() => TextField(
                              autocorrect: false,
                              enableSuggestions: false,
                              keyboardType: TextInputType.visiblePassword,
                              focusNode: fieldFocusNode,
                              style: const TextStyle(
                                fontSize: 16,
                                height: 1.25,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              cursorColor:
                                  Theme.of(context).textTheme.titleLarge?.color,
                              decoration: InputDecoration(
                                  counterText: '',
                                  hintText: _idInputFocused.value
                                      ? null
                                      : translate('Enter Remote ID'),
                                  hintStyle: TextStyle(
                                      fontWeight: FontWeight.w400,
                                      color: MsColors.of(context).muted),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 14)),
                              controller: fieldTextEditingController,
                              inputFormatters: [IDTextInputFormatter()],
                              onChanged: (v) {
                                _idController.id = v;
                              },
                              onSubmitted: (_) {
                                onConnect();
                              },
                            ).workaroundFreezeLinuxMint());
                      },
                      onSelected: (option) {
                        setState(() {
                          _idController.id = option.id;
                          FocusScope.of(context).unfocus();
                        });
                      },
                      optionsViewBuilder: (BuildContext context,
                          AutocompleteOnSelected<Peer> onSelected,
                          Iterable<Peer> options) {
                        options = _autocompleteOpts;
                        // Each tile is 52 high; the panel adds 4 of air on each side
                        final maxHeight =
                            (options.length * 52.0 + 8).clamp(0.0, 216.0);

                        return Align(
                          alignment: Alignment.topLeft,
                          child: Container(
                              margin: const EdgeInsets.only(top: 4),
                              decoration: msPanelDecoration(context),
                              child: ClipRRect(
                                  borderRadius: MsRadius.container,
                                  child: Material(
                                    type: MaterialType.transparency,
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxHeight: maxHeight,
                                        maxWidth: 319,
                                      ),
                                      child: _allPeersLoader.peers.isEmpty &&
                                              !_allPeersLoader.isPeersLoaded
                                          ? Container(
                                              height: 80,
                                              child: Center(
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              ))
                                          : Padding(
                                              padding: EdgeInsets.zero,
                                              child: ListView(
                                                padding:
                                                    const EdgeInsets.all(4),
                                                children: options
                                                    .map((peer) =>
                                                        AutocompletePeerTile(
                                                            onSelect: () =>
                                                                onSelected(
                                                                    peer),
                                                            peer: peer))
                                                    .toList(),
                                              ),
                                            ),
                                    ),
                                  ))),
                        );
                      },
                    ))),
            const SizedBox(width: 8),
            SizedBox(
              height: 40.0,
              child: ElevatedButton(
                onPressed: () {
                  onConnect();
                },
                child: Text(translate("Connect")),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              height: 40.0,
              width: 40.0,
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: MsRadius.piece,
              ),
              child: SizedBox.expand(
                child: StatefulBuilder(
                  builder: (context, setState) {
                    var offset = Offset(0, 0);
                    return Obx(() => InkWell(
                          borderRadius: MsRadius.piece,
                          child: Tooltip(
                            message: translate('More'),
                            child: AnimatedRotation(
                              turns: _menuOpen.value ? 0.5 : 0,
                              duration: msMotion(context, kMsSlideDuration),
                              child: const Icon(MsIcons.chevronDown, size: 16),
                            ),
                          ),
                          onTapDown: (e) {
                            offset = e.globalPosition;
                          },
                          onTap: () async {
                            _menuOpen.value = true;
                            final x = offset.dx;
                            final y = offset.dy;
                            await mod_menu
                                .showMenu(
                              context: context,
                              position: RelativeRect.fromLTRB(x, y, x, y),
                              items: [
                                (
                                  'Transfer file',
                                  () => onConnect(isFileTransfer: true)
                                ),
                                if (!isViewCameraMenuHidden())
                                  (
                                    'View camera',
                                    () => onConnect(isViewCamera: true)
                                  ),
                                if (!isTerminalMenuHidden())
                                  (
                                    '${translate('Terminal')} (beta)',
                                    () => onConnect(isTerminal: true)
                                  ),
                                // `connect` routes this through the
                                // desktop path only; the peer card gates
                                // it the same way.
                                if (isDesktop && !isTcpTunnelingMenuHidden())
                                  (
                                    'TCP tunneling',
                                    () => onConnect(isTcpTunneling: true)
                                  ),
                              ]
                                  .map<MenuEntryBase<String>>(
                                      (e) => MenuEntryButton<String>(
                                            childBuilder: (TextStyle? style) =>
                                                Text(
                                              translate(e.$1),
                                              style: style,
                                            ),
                                            proc: () => e.$2(),
                                            padding: EdgeInsets.symmetric(
                                                horizontal:
                                                    kDesktopMenuPadding.left),
                                            dismissOnClicked: true,
                                          ))
                                  .followedBy([
                                    MenuEntryDivider<String>(),
                                    _requestApprovalMenu(context),
                                  ])
                                  .map((e) => e.build(
                                      context,
                                      const MenuConfig(
                                          commonColor:
                                              CustomPopupMenuTheme.commonColor,
                                          height: CustomPopupMenuTheme.height,
                                          dividerHeight: CustomPopupMenuTheme
                                              .dividerHeight)))
                                  .expand((i) => i)
                                  .toList(),
                              elevation: 8,
                            )
                                .then((_) {
                              _menuOpen.value = false;
                            });
                          },
                        ));
                  },
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
