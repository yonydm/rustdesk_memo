import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

// Home window of the incoming-only build (the one Memosoft hands to its customers), drawn
// with the Memosoft design system: a small uppercase label over a 1 px rule with a 32 px
// accent run, tabular figures, and square icon buttons that turn orange on hover.

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color _muted(BuildContext context) =>
    _isDark(context) ? const Color(0xFF808080) : MyTheme.mutedForeground;

Color _rule(BuildContext context) =>
    _isDark(context) ? MyTheme.darkBorder : MyTheme.border;

TextStyle _labelStyle(BuildContext context) => TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.54,
    color: _muted(context));

void _copy(String text) {
  Clipboard.setData(ClipboardData(text: text));
  showToast(translate('Copied'));
}

class MsIncomingTip extends StatelessWidget {
  const MsIncomingTip({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 25, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            translate('incoming_only_title'),
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.27,
                height: 1.2,
                color: Theme.of(context).textTheme.titleLarge?.color),
          ),
          const SizedBox(height: 6),
          Text(
            translate('incoming_only_desk_tip'),
            style:
                TextStyle(fontSize: 13, height: 1.5, color: _muted(context)),
          ),
        ],
      ),
    );
  }
}

class _MsSectionHeader extends StatelessWidget {
  final String label;

  const _MsSectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _labelStyle(context),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 2,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.bottomLeft,
                child: Container(height: 1, color: _rule(context)),
              ),
              Container(width: 32, height: 2, color: MyTheme.accent),
            ],
          ),
        ),
      ],
    );
  }
}

class _MsIconButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _MsIconButton(
      {required this.icon, required this.tooltip, required this.onPressed});

  @override
  State<_MsIconButton> createState() => _MsIconButtonState();
}

class _MsIconButtonState extends State<_MsIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onPressed,
          child: Container(
            width: 36,
            height: 36,
            color: _hover ? Theme.of(context).hoverColor : Colors.transparent,
            child: Icon(widget.icon,
                size: 16, color: _hover ? MyTheme.accent : _muted(context)),
          ),
        ),
      ),
    );
  }
}

class MsIncomingIdBoard extends StatelessWidget {
  const MsIncomingIdBoard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final model = gFFI.serverModel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 17, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MsSectionHeader(label: translate('ID')),
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onDoubleTap: () => _copy(model.serverId.text),
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: model.serverId,
                      builder: (context, value, _) => FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value.text,
                          style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.36,
                              fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                      ),
                    ),
                  ),
                ),
                _MsIconButton(
                  icon: Icons.content_copy_outlined,
                  tooltip: translate('Copy to clipboard'),
                  onPressed: () => _copy(model.serverId.text),
                ),
                _MsIconButton(
                  icon: Icons.more_vert,
                  tooltip: translate('Settings'),
                  onPressed: DesktopTabPage.onAddSetting,
                ),
              ],
            ),
          ).marginOnly(top: 6),
        ],
      ),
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
          final showOneTime = model.approveMode != 'click' &&
              model.verificationMethod != kUsePermanentPassword;
          // The unattended build uses a preset password the customer never has to pass on.
          if (!showOneTime) {
            return const SizedBox(height: 8);
          }
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 17, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MsSectionHeader(label: translate('One-time Password')),
                SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onDoubleTap: () => _copy(model.serverPasswd.text),
                          child: ValueListenableBuilder<TextEditingValue>(
                            valueListenable: model.serverPasswd,
                            builder: (context, value, _) => FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                value.text,
                                style: const TextStyle(
                                    fontFamily: 'GeistMono',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.5),
                              ),
                            ),
                          ),
                        ),
                      ),
                      _MsIconButton(
                        icon: Icons.refresh,
                        tooltip: translate('Refresh Password'),
                        onPressed: () => bind.mainUpdateTemporaryPassword(),
                      ),
                      _MsIconButton(
                        icon: Icons.content_copy_outlined,
                        tooltip: translate('Copy to clipboard'),
                        onPressed: () => _copy(model.serverPasswd.text),
                      ),
                    ],
                  ),
                ).marginOnly(top: 6),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Replaces the gradient help card (install, update, errors) in the incoming-only window.
class MsIncomingCard extends StatelessWidget {
  final String title;
  final String content;
  final String btnText;
  final GestureTapCallback onPressed;
  final double marginTop;
  final VoidCallback? onClose;

  const MsIncomingCard(
      {Key? key,
      required this.title,
      required this.content,
      required this.btnText,
      required this.onPressed,
      required this.marginTop,
      this.onClose})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final rule = BorderSide(color: _rule(context), width: 1);
    return Container(
      margin: EdgeInsets.fromLTRB(20, marginTop, 25, 8),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
      decoration: BoxDecoration(
        border: Border(
          top: const BorderSide(color: MyTheme.accent, width: 2),
          left: rule,
          right: rule,
          bottom: rule,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty || onClose != null)
            Row(
              children: [
                Expanded(
                  child: Text(translate(title).toUpperCase(),
                      style: _labelStyle(context)),
                ),
                if (onClose != null)
                  _MsIconButton(
                    icon: Icons.close,
                    tooltip: translate('Close'),
                    onPressed: onClose!,
                  ),
              ],
            ),
          if (content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 8),
              child: Text(
                translate(content),
                style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: Theme.of(context).textTheme.bodyMedium?.color),
              ),
            ),
          if (btnText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12, right: 8),
              child: SizedBox(
                height: 36,
                child: ElevatedButton(
                  onPressed: onPressed,
                  child: Text(translate(btnText)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
