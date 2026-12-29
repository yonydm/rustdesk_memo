import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/memosoft_design.dart';
import 'package:flutter_hbb/desktop/pages/desktop_setting_page.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

// "Your desktop" of the home window, with the Memosoft design system: the side bar of the full
// client and the whole window of the incoming-only build (the one handed to the customers).

const _kInset = 24.0;
// The icon buttons have 8 px of air around the icon
const _kActionsInset = _kInset - 8;

void _copy(String text) {
  Clipboard.setData(ClipboardData(text: text));
  showToast(translate('Copied'));
}

class MsIncomingTip extends StatelessWidget {
  final String title;
  final String tip;
  final Widget? trailing;

  const MsIncomingTip(
      {Key? key,
      this.title = 'incoming_only_title',
      this.tip = 'incoming_only_desk_tip',
      this.trailing})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(_kInset, _kInset, _kInset, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty)
            trailing == null
                ? MsSectionTitle(translate(title))
                : Row(children: [
                    Expanded(child: MsSectionTitle(translate(title))),
                    const SizedBox(width: 8),
                    trailing!,
                  ]),
          if (title.isNotEmpty) const SizedBox(height: 4),
          Text(
            translate(tip),
            style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                color: MsColors.of(context).mutedFrame),
          ),
        ],
      ),
    );
  }
}

/// A value the customer reads aloud, under its small uppercase label.
class _MsBoard extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextStyle style;
  final bool canCopy;
  final List<Widget> actions;

  const _MsBoard(
      {required this.label,
      required this.controller,
      required this.style,
      required this.canCopy,
      required this.actions});

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(_kInset, 20, _kActionsInset, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.54,
                  color: colors.mutedFrame),
            ),
          ),
          SizedBox(
            height: 36,
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onDoubleTap: canCopy ? () => _copy(controller.text) : null,
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: controller,
                      builder: (context, value, _) => FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(value.text,
                            style: style.copyWith(color: colors.ink)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                ...actions,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MsIncomingIdBoard extends StatelessWidget {
  const MsIncomingIdBoard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final model = gFFI.serverModel;
    return _MsBoard(
      label: translate('ID'),
      controller: model.serverId,
      canCopy: true,
      style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.48,
          fontFeatures: [FontFeature.tabularFigures()]),
      actions: [
        MsIconButton(
          icon: MsIcons.copy,
          tooltip: translate('Copy to clipboard'),
          onPressed: () => _copy(model.serverId.text),
        ),
        // The full client has it in the title bar
        if (bind.isIncomingOnly())
          MsIconButton(
            icon: MsIcons.settings,
            tooltip: translate('Settings'),
            onPressed: DesktopTabPage.onAddSetting,
          ),
      ],
    );
  }
}

class MsIncomingPasswordBoard extends StatelessWidget {
  const MsIncomingPasswordBoard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: gFFI.serverModel,
      child: Consumer<ServerModel>(
        builder: (context, model, child) {
          final isIncomingOnly = bind.isIncomingOnly();
          final showOneTime = model.approveMode != 'click' &&
              model.verificationMethod != kUsePermanentPassword;
          // The unattended build uses a preset password the customer never has to pass on.
          if (!showOneTime && isIncomingOnly) {
            return const SizedBox(height: 24);
          }
          return _MsBoard(
            label: translate('One-time Password'),
            controller: model.serverPasswd,
            canCopy: showOneTime,
            style: const TextStyle(
                fontFamily: 'GeistMono',
                fontSize: 20,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5),
            actions: [
              if (showOneTime)
                MsIconButton(
                  icon: MsIcons.refresh,
                  tooltip: translate('Refresh Password'),
                  onPressed: () => bind.mainUpdateTemporaryPassword(),
                ),
              if (showOneTime)
                MsIconButton(
                  icon: MsIcons.copy,
                  tooltip: translate('Copy to clipboard'),
                  onPressed: () => _copy(model.serverPasswd.text),
                ),
              if (!isIncomingOnly && !bind.isDisableSettings())
                MsIconButton(
                  icon: MsIcons.pencil,
                  tooltip: translate('Change Password'),
                  onPressed: () =>
                      DesktopSettingPage.switch2page(SettingsTabKey.safety),
                ),
            ],
          ).marginOnly(bottom: isIncomingOnly ? 20 : 8);
        },
      ),
    );
  }
}

/// Replaces the gradient help card (install, update, errors) in Memosoft builds (`Alerta`).
class MsIncomingCard extends StatelessWidget {
  final String title;
  final String content;
  final String btnText;
  final GestureTapCallback onPressed;
  final double marginTop;
  final VoidCallback? onClose;
  final bool warning;

  const MsIncomingCard(
      {Key? key,
      required this.title,
      required this.content,
      required this.btnText,
      required this.onPressed,
      required this.marginTop,
      this.onClose,
      this.warning = false})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    // In the incoming-only build the card sits on the center, not on the frame
    final onCenter = bind.isIncomingOnly();
    return Container(
      margin: onCenter
          ? const EdgeInsets.fromLTRB(12, 0, 12, 12)
          : EdgeInsets.fromLTRB(12, marginTop, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: onCenter ? colors.band : colors.center,
        borderRadius: MsRadius.piece,
        border: Border.all(color: colors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(warning ? MsIcons.triangleAlert : MsIcons.info,
                      size: 16, color: warning ? colors.warning : colors.info)
                  .marginOnly(top: 1),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (title.isNotEmpty)
                      Text(
                        translate(title),
                        style: TextStyle(
                            fontSize: 13,
                            height: 18 / 13,
                            fontWeight: FontWeight.w600,
                            color: colors.ink),
                      ),
                    if (content.isNotEmpty)
                      Text(
                        translate(content),
                        style: TextStyle(
                            fontSize: 13, height: 18 / 13, color: colors.ink),
                      ),
                  ],
                ),
              ),
              if (onClose != null)
                MsIconButton(
                  icon: MsIcons.x,
                  tooltip: translate('Close'),
                  onPressed: onClose!,
                ),
            ],
          ),
          if (btnText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: colors.center,
                  minimumSize: const Size(0, 32),
                  textStyle: const TextStyle(
                      fontFamily: MyTheme.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w500),
                ),
                onPressed: onPressed,
                child: Text(translate(btnText)),
              ),
            ),
        ],
      ),
    );
  }
}
