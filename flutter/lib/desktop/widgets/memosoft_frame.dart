import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/memosoft_design.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/native/win32.dart'
    if (dart.library.html) 'package:flutter_hbb/web/win32.dart';

// Memosoft: the frame (title bar, side bar and the strips around the center) is one piece of color and
// the center, the only part that changes, sits inside it. What is active joins the center.

/// Title bar of the main window. The one of the session windows keeps the RustDesk height
/// because the remote canvas is measured from it.
const double kMsBarHeight = 56;
const double kMsBarButtonSize = 36;
const double kMsSideWidth = 256;
const double kMsGap = 12;

/// Where the tabs start: past the side bar, clear of the rounded corner of the center.
const double kMsTabsStart = kMsSideWidth + 28;

Color? _windowBorder;

/// Gives the border of the window the color of the theme.
void msPaintWindowBorder(BuildContext context) {
  final color = MsColors.of(context).line;
  if (!isWindows || color == _windowBorder) return;
  _windowBorder = color;
  setWindowsBorderColor_(color.red, color.green, color.blue);
}

const _kJoinRadius = Radius.circular(12);

/// Logo of the title bar in the incoming-only build, whose home has no [MsFrame]: there it goes to the left end and
/// shrinks. The other builds have it in the side bar and only leave its room before the tabs.
class MsBarLogo extends StatelessWidget {
  const MsBarLogo({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < kMsTabsStart * 2;
    if (!bind.isIncomingOnly()) {
      return SizedBox(width: narrow ? 0 : kMsTabsStart);
    }
    // loadLogo() brings a margin of 12 at the top and the sides
    if (narrow) {
      return Flexible(
        flex: 100,
        child: Padding(
          padding: const EdgeInsets.only(left: 14, bottom: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(height: 32, child: loadLogo()),
          ),
        ),
      );
    }
    return SizedBox(
      width: kMsTabsStart,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 12),
          // Half of that top margin, to center it in the bar
          child: Transform.translate(
            offset: const Offset(0, -6),
            child: SizedBox(width: kMsSideWidth - 24, child: loadLogo()),
          ),
        ),
      ),
    );
  }
}

/// The rounded area where the content changes.
class MsCenter extends StatelessWidget {
  final Widget child;

  const MsCenter({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    return Container(
      // The border goes over the content, so that the content never covers its corners
      foregroundDecoration: BoxDecoration(
        borderRadius: MsRadius.container,
        border: Border.all(color: colors.line),
      ),
      child: ClipRRect(
        borderRadius: MsRadius.container,
        child: Material(color: colors.center, child: child),
      ),
    );
  }
}

/// Logo at the top of the side bar, level with the top of the center.
class _MsSideLogo extends StatelessWidget {
  const _MsSideLogo();

  @override
  Widget build(BuildContext context) {
    // Without the margin of 12 that loadLogo() brings at the top. The fixed height keeps the side
    // bar in place while the image loads.
    return SizedBox(
      height: 40,
      child: OverflowBox(
        alignment: Alignment.bottomLeft,
        maxHeight: 52,
        child: Container(
          height: 52,
          width: kMsSideWidth,
          alignment: Alignment.topLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: loadLogo(),
        ),
      ),
    );
  }
}

/// Side bar and center of a page. The side bar is 1 px wider and painted on top: its active item
/// has to cover the line of the center.
class MsFrame extends StatelessWidget {
  final Widget side;
  final Widget center;

  const MsFrame({Key? key, required this.side, required this.center})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Material, not a plain color: the hover of the buttons is painted on it
    return Material(
      color: MsColors.of(context).frame,
      child: Stack(
        children: [
          Positioned.fill(
            left: kMsSideWidth,
            right: kMsGap,
            bottom: kMsGap,
            child: MsCenter(child: center),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: kMsSideWidth + 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!bind.isIncomingOnly()) const _MsSideLogo(),
                Expanded(child: side),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `BarraLateral` item.
class MsSideItem extends StatefulWidget {
  final IconData icon;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const MsSideItem(
      {Key? key,
      required this.icon,
      required this.text,
      required this.selected,
      required this.onTap})
      : super(key: key);

  @override
  State<MsSideItem> createState() => _MsSideItemState();
}

class _MsSideItemState extends State<MsSideItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    final selected = widget.selected;
    final color = selected || _hover ? colors.ink : colors.mutedFrame;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Row(
        children: [
          Icon(widget.icon, size: 16, color: selected ? colors.brand : color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 14,
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: Padding(
        padding: EdgeInsets.fromLTRB(kMsGap, 0, selected ? 0 : kMsGap + 1, 4),
        child: SizedBox(
          height: 40,
          child: CustomPaint(
            painter: selected
                ? _JoinPainter(colors, side: AxisDirection.right)
                : null,
            child: InkWell(
              onTap: widget.onTap,
              onHover: (value) => setState(() => _hover = value),
              borderRadius: MsRadius.piece,
              hoverColor: selected ? Colors.transparent : colors.hover,
              focusColor: colors.hoverStrong,
              child: row,
            ),
          ),
        ),
      ),
    );
  }
}

/// `Solapa` background: joined to the center below when selected, a rounded hover otherwise.
class MsTabShape extends StatelessWidget {
  final bool selected;
  final bool hover;
  final Widget child;

  const MsTabShape(
      {Key? key,
      required this.selected,
      required this.hover,
      required this.child})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    if (selected) {
      return CustomPaint(
        painter: _JoinPainter(colors, side: AxisDirection.down),
        child: child,
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          top: 4,
          bottom: 4,
          child: AnimatedContainer(
            duration: msMotion(context, kMsHoverDuration),
            decoration: BoxDecoration(
              color: hover ? colors.hover : colors.hover.withOpacity(0),
              borderRadius: MsRadius.piece,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Draws the active piece, open towards [side], with the two curves that join it to the center.
/// It paints 12 px outside its box on both ends, and over the line of the center.
class _JoinPainter extends CustomPainter {
  final MsColors colors;
  final AxisDirection side;

  _JoinPainter(this.colors, {required this.side});

  @override
  void paint(Canvas canvas, Size size) {
    final Path shape;
    final Rect seam;
    if (side == AxisDirection.right) {
      final x = size.width - .5;
      final bottom = size.height - .5;
      shape = Path()
        ..moveTo(x, -11.5)
        ..arcToPoint(Offset(x - 12, .5), radius: _kJoinRadius)
        ..lineTo(12.5, .5)
        ..arcToPoint(const Offset(.5, 12.5),
            radius: _kJoinRadius, clockwise: false)
        ..lineTo(.5, bottom - 12)
        ..arcToPoint(Offset(12.5, bottom),
            radius: _kJoinRadius, clockwise: false)
        ..lineTo(x - 12, bottom)
        ..arcToPoint(Offset(x, bottom + 12), radius: _kJoinRadius);
      seam = Rect.fromLTRB(size.width - 1, -11, size.width, size.height + 11);
    } else {
      final y = size.height + .5;
      final right = size.width - .5;
      shape = Path()
        ..moveTo(-11.5, y)
        ..arcToPoint(Offset(.5, y - 12), radius: _kJoinRadius, clockwise: false)
        ..lineTo(.5, 12.5)
        ..arcToPoint(const Offset(12.5, .5), radius: _kJoinRadius)
        ..lineTo(right - 12, .5)
        ..arcToPoint(Offset(right, 12.5), radius: _kJoinRadius)
        ..lineTo(right, y - 12)
        ..arcToPoint(Offset(right + 12, y),
            radius: _kJoinRadius, clockwise: false);
      seam = Rect.fromLTRB(-11, size.height, size.width + 11, size.height + 1);
    }
    canvas.drawPath(shape, Paint()..color = colors.center);
    canvas.drawRect(seam, Paint()..color = colors.center);
    canvas.drawPath(
        shape,
        Paint()
          ..color = colors.line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_JoinPainter oldDelegate) =>
      oldDelegate.colors != colors || oldDelegate.side != side;
}
