import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/login.dart';
import 'package:flutter_hbb/common/widgets/memosoft_design.dart';
import 'package:get/get.dart';

const double _kTileHeight = 60;
// One 40 px option with its 4 px of air, and the line
const double _kOptionsHeight = 49;

/// Memosoft: bottom of the side bar. Shows who is logged in; clicking it makes the tile grow
/// upwards into the account menu (`ContenedorQueCrece`).
class MsAccountTile extends StatefulWidget {
  const MsAccountTile({Key? key}) : super(key: key);

  @override
  State<MsAccountTile> createState() => _MsAccountTileState();
}

class _MsAccountTileState extends State<MsAccountTile> {
  final _boxKey = GlobalKey();
  bool _hover = false;
  bool _focus = false;
  bool _open = false;

  Future<void> _openMenu() async {
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject() as RenderBox;
    final tile = _boxKey.currentContext!.findRenderObject() as RenderBox;
    final origin = tile.localToGlobal(Offset.zero, ancestor: overlay);
    setState(() => _open = true);
    final logout = await showGeneralDialog<bool>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: true,
      barrierLabel: translate('Close'),
      barrierColor: Colors.transparent,
      transitionDuration: msMotion(context, kMsGrowDuration),
      pageBuilder: (_, animation, __) => Stack(
        children: [
          Positioned(
            left: origin.dx,
            width: tile.size.width,
            bottom: overlay.size.height - origin.dy - tile.size.height,
            child: _AccountPanel(
                animation: CurvedAnimation(parent: animation, curve: kMsCurve)),
          ),
        ],
      ),
      // The panel animates itself
      transitionBuilder: (_, __, ___, child) => child,
    );
    if (mounted) setState(() => _open = false);
    if (logout == true) logOutConfirmDialog();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!gFFI.userModel.isLogin) return const Offstage();
      final colors = MsColors.of(context);
      final active = _hover || _focus || _open;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 13, 12),
        child: InkWell(
          key: _boxKey,
          onTap: _openMenu,
          onHover: (value) => setState(() => _hover = value),
          onFocusChange: (value) => setState(() => _focus = value),
          borderRadius: MsRadius.container,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: AnimatedContainer(
            duration: msMotion(context, kMsHoverDuration),
            height: _kTileHeight,
            decoration: BoxDecoration(
              color: active ? colors.center : colors.center.withOpacity(0),
              borderRadius: MsRadius.container,
              border: Border.all(
                  color: active ? colors.line : colors.line.withOpacity(0)),
            ),
            child: _AccountHeader(active: active),
          ),
        ),
      );
    });
  }
}

class _AccountHeader extends StatelessWidget {
  final bool active;
  final Animation<double>? turn;

  const _AccountHeader({required this.active, this.turn});

  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    final letters = words.length > 1
        ? words.first.characters.first + words.last.characters.first
        : words.first.characters.take(1).toString();
    return letters.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    final user = gFFI.userModel;
    final name = user.displayNameOrUserName;
    final chevron = Icon(MsIcons.chevronUp,
        size: 16, color: active ? colors.ink : colors.mutedFrame);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.center,
              borderRadius: MsRadius.piece,
              border: Border.all(color: colors.line),
            ),
            child: Text(
              _initials(name),
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: colors.ink),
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
                      color: colors.ink),
                ),
                Text(
                  '@${user.userName.value}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12, height: 1.25, color: colors.mutedFrame),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          turn == null
              ? chevron
              : RotationTransition(turns: turn!, child: chevron),
        ],
      ),
    );
  }
}

/// The open tile: the options are uncovered above the header as it grows.
class _AccountPanel extends StatelessWidget {
  final Animation<double> animation;

  const _AccountPanel({required this.animation});

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    return Container(
      decoration: msPanelDecoration(context),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: MsRadius.container,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizeTransition(
              sizeFactor: animation,
              axisAlignment: 1,
              child: SizedBox(
                height: _kOptionsHeight,
                child: Column(
                  children: [
                    const Padding(
                        padding: EdgeInsets.all(4), child: _LogoutOption()),
                    Container(height: 1, color: colors.line),
                  ],
                ),
              ),
            ),
            InkWell(
              onTap: () => Navigator.of(context).pop(),
              hoverColor: Colors.transparent,
              child: SizedBox(
                height: _kTileHeight - 2,
                child: _AccountHeader(
                    active: true,
                    turn: Tween(begin: 0.0, end: 0.5).animate(animation)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoutOption extends StatefulWidget {
  const _LogoutOption({Key? key}) : super(key: key);

  @override
  State<_LogoutOption> createState() => _LogoutOptionState();
}

class _LogoutOptionState extends State<_LogoutOption> {
  bool _highlighted = false;

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    final color = _highlighted ? colors.danger : colors.ink;
    return InkWell(
      autofocus: true,
      onTap: () => Navigator.of(context).pop(true),
      onHover: (value) => setState(() => _highlighted = value),
      borderRadius: MsRadius.piece,
      hoverColor: colors.hoverDanger,
      focusColor: colors.hover,
      child: SizedBox(
        height: 40,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(MsIcons.logOut,
                  size: 16, color: _highlighted ? colors.danger : colors.muted),
              const SizedBox(width: 10),
              Text(translate('Logout'),
                  style: TextStyle(fontSize: 14, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
