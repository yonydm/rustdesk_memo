import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/login.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

/// Memosoft: height of both home footers (account on the left, status on the right), so that
/// their top lines match. With the 1px line it adds up to 64px, as in the web and desktop apps.
const double kMsFooterHeight = 63;

const _kPadding = EdgeInsets.symmetric(horizontal: 16);

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;
Color _textColor(BuildContext context) =>
    _isDark(context) ? const Color(0xFFFAFAFA) : MyTheme.foreground;
Color _hoverColor(BuildContext context) =>
    _isDark(context) ? const Color(0xFF101010) : const Color(0xFFF7F7F7);

Widget _icon(String name, Color color) => SvgPicture.asset(
      'assets/$name.svg',
      width: 16,
      height: 16,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );

/// Memosoft: bottom of the left pane. Shows who is logged in; clicking it opens the account
/// menu upwards. Same design as the user footer of the other Memosoft apps.
class MsAccountTile extends StatefulWidget {
  const MsAccountTile({Key? key}) : super(key: key);

  @override
  State<MsAccountTile> createState() => _MsAccountTileState();
}

class _MsAccountTileState extends State<MsAccountTile> {
  bool _hover = false;
  bool _open = false;

  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    final letters = words.length > 1
        ? words.first.characters.first + words.last.characters.first
        : words.first.characters.take(1).toString();
    return letters.toUpperCase();
  }

  Future<void> _openMenu() async {
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;
    final tile = context.findRenderObject() as RenderBox;
    final origin = tile.localToGlobal(Offset.zero, ancestor: overlay);
    setState(() => _open = true);
    final logout = await showGeneralDialog<bool>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: true,
      barrierLabel: translate('Close'),
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 100),
      pageBuilder: (_, __, ___) => Stack(
        children: [
          Positioned(
            left: origin.dx,
            width: tile.size.width,
            // Rests on the top line of the footer
            bottom: overlay.size.height - origin.dy,
            child: const _AccountMenu(),
          ),
        ],
      ),
    );
    if (mounted) setState(() => _open = false);
    if (logout == true) logOutConfirmDialog();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final user = gFFI.userModel;
      if (!user.isLogin) return const Offstage();
      final name = user.displayNameOrUserName;
      final textColor = _textColor(context);
      final mutedColor =
          _isDark(context) ? const Color(0xFF808080) : MyTheme.mutedForeground;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1),
          InkWell(
            onTap: _openMenu,
            onHover: (value) => setState(() => _hover = value),
            child: Container(
              height: kMsFooterHeight,
              padding: _kPadding,
              color: _hover || _open ? _hoverColor(context) : null,
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        border: Border.all(
                            color: MyTheme.accent.withOpacity(0.5))),
                    child: Text(
                      _initials(name),
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: textColor),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 14,
                              height: 1.25,
                              fontWeight: FontWeight.w500,
                              color: textColor),
                        ),
                        Text(
                          '@${user.userName.value}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12, height: 1.25, color: mutedColor),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _icon('ms_chevrons_up_down', mutedColor),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _AccountMenu extends StatefulWidget {
  const _AccountMenu({Key? key}) : super(key: key);

  @override
  State<_AccountMenu> createState() => _AccountMenuState();
}

class _AccountMenuState extends State<_AccountMenu> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    // Red only while highlighted: red background and white text
    final highlighted = _hover || _focus;
    final color = highlighted ? Colors.white : _textColor(context);
    final error =
        _isDark(context) ? const Color(0xFFFF6467) : const Color(0xFFE7000B);
    return Material(
      color: Theme.of(context).colorScheme.background,
      elevation: 4,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: MyTheme.accent, width: 2))),
        child: InkWell(
          onTap: () => Navigator.of(context).pop(true),
          onHover: (value) => setState(() => _hover = value),
          onFocusChange: (value) => setState(() => _focus = value),
          child: Container(
            height: 40,
            padding: _kPadding,
            color: highlighted ? error : null,
            child: Row(
              children: [
                _icon('ms_log_out', color),
                const SizedBox(width: 10),
                Text(translate('Logout'),
                    style: TextStyle(fontSize: 14, color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
