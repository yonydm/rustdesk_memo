import 'package:flutter/material.dart';

// Memosoft design system (D:\dev\systemdesing): frame of one color, rounded center. The values
// come from its tokens.json; screens must not write colors or radii by hand.

/// The two radii of the system, plus the few listed exceptions.
class MsRadius {
  MsRadius._();

  /// `radio-contenedor`: the center and everything that opens (menus, dialogs, toasts).
  static const container = BorderRadius.all(Radius.circular(16));

  /// `radio-pieza`: everything inside, including the hover.
  static const piece = BorderRadius.all(Radius.circular(12));

  /// `radio-interior`: a piece inside another piece (the key of a segmented control).
  static const inner = BorderRadius.all(Radius.circular(8));

  /// `radio-casilla`
  static const checkbox = BorderRadius.all(Radius.circular(6));
}

class MsColors {
  final Color brand;
  final Color onBrand;
  final Color frame;
  final Color center;
  final Color band;
  final Color key;
  final Color ink;
  final Color muted;
  final Color mutedFrame;
  final Color line;
  final Color fieldBorder;
  final Color hover;
  final Color hoverStrong;
  final Color hoverDanger;
  final Color danger;
  final Color dangerFill;
  final Color success;
  final Color warning;
  final Color info;
  final BoxShadow shadow;

  const MsColors._({
    required this.brand,
    required this.onBrand,
    required this.frame,
    required this.center,
    required this.band,
    required this.key,
    required this.ink,
    required this.muted,
    required this.mutedFrame,
    required this.line,
    required this.fieldBorder,
    required this.hover,
    required this.hoverStrong,
    required this.hoverDanger,
    required this.danger,
    required this.dangerFill,
    required this.success,
    required this.warning,
    required this.info,
    required this.shadow,
  });

  static const light = MsColors._(
    brand: Color(0xFFF97316),
    onBrand: Colors.white,
    frame: Color(0xFFF3F3F3),
    center: Colors.white,
    band: Color(0xFFF3F3F3),
    key: Colors.white,
    ink: Color(0xFF161616),
    muted: Color(0xFF636363),
    mutedFrame: Color(0xFF5A5A5A),
    line: Color(0xFFE4E4E4),
    fieldBorder: Color(0xFF8C8C8C),
    hover: Color(0x0F161616),
    hoverStrong: Color(0x1A161616),
    hoverDanger: Color(0x24A63D37),
    danger: Color(0xFFA63D37),
    dangerFill: Color(0xFFA63D37),
    success: Color(0xFF047857),
    warning: Color(0xFFB45309),
    info: Color(0xFF1D5FD1),
    shadow: BoxShadow(
        color: Color(0x14000000), offset: Offset(0, 6), blurRadius: 16),
  );

  static const dark = MsColors._(
    brand: Color(0xFFF97316),
    onBrand: Colors.white,
    frame: Color(0xFF17181A),
    center: Color(0xFF0D0E0F),
    band: Color(0xFF17181A),
    key: Color(0xFF2A2C2F),
    ink: Color(0xFFF2F2F2),
    muted: Color(0xFFA0A3A8),
    mutedFrame: Color(0xFFADB0B5),
    line: Color(0xFF26282B),
    fieldBorder: Color(0xFF6B6E73),
    hover: Color(0x0FF5F5F5),
    hoverStrong: Color(0x1FF5F5F5),
    hoverDanger: Color(0x24E0918A),
    danger: Color(0xFFE0918A),
    dangerFill: Color(0xFFA63D37),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    info: Color(0xFF7FABFF),
    shadow: BoxShadow(
        color: Color(0x73000000), offset: Offset(0, 8), blurRadius: 20),
  );

  static MsColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

/// Lucide icons (assets/fonts/lucide.ttf, 0.468.0). Unused glyphs are dropped at build time.
class MsIcons {
  MsIcons._();

  static const _family = 'Lucide';

  static const arrowDownLeft = IconData(0xe047, fontFamily: _family);
  static const arrowLeft = IconData(0xe04c, fontFamily: _family);
  static const arrowLeftRight = IconData(0xe249, fontFamily: _family);
  static const arrowRight = IconData(0xe04d, fontFamily: _family);
  static const arrowUp = IconData(0xe04e, fontFamily: _family);
  static const arrowUpDown = IconData(0xe380, fontFamily: _family);
  static const arrowUpRight = IconData(0xe051, fontFamily: _family);
  static const ban = IconData(0xe055, fontFamily: _family);
  static const bookUser = IconData(0xe551, fontFamily: _family);
  static const check = IconData(0xe070, fontFamily: _family);
  static const chevronDown = IconData(0xe071, fontFamily: _family);
  static const chevronLeft = IconData(0xe072, fontFamily: _family);
  static const chevronRight = IconData(0xe073, fontFamily: _family);
  static const chevronsRight = IconData(0xe077, fontFamily: _family);
  static const chevronUp = IconData(0xe074, fontFamily: _family);
  static const circleAlert = IconData(0xe07b, fontFamily: _family);
  static const circleCheck = IconData(0xe225, fontFamily: _family);
  static const circleDot = IconData(0xe348, fontFamily: _family);
  static const circleHelp = IconData(0xe082, fontFamily: _family);
  static const circlePause = IconData(0xe084, fontFamily: _family);
  static const circleX = IconData(0xe088, fontFamily: _family);
  static const clipboard = IconData(0xe089, fontFamily: _family);
  static const clipboardPaste = IconData(0xe3eb, fontFamily: _family);
  static const copy = IconData(0xe0a2, fontFamily: _family);
  static const ellipsis = IconData(0xe0ba, fontFamily: _family);
  static const ellipsisVertical = IconData(0xe0bb, fontFamily: _family);
  static const externalLink = IconData(0xe0bd, fontFamily: _family);
  static const eye = IconData(0xe0be, fontFamily: _family);
  static const eyeOff = IconData(0xe0bf, fontFamily: _family);
  static const file = IconData(0xe0c4, fontFamily: _family);
  static const files = IconData(0xe0d3, fontFamily: _family);
  static const fileUp = IconData(0xe32a, fontFamily: _family);
  static const folder = IconData(0xe0dc, fontFamily: _family);
  static const folderInput = IconData(0xe337, fontFamily: _family);
  static const folderPlus = IconData(0xe0de, fontFamily: _family);
  static const globe = IconData(0xe0eb, fontFamily: _family);
  static const gripHorizontal = IconData(0xe0ed, fontFamily: _family);
  static const gripVertical = IconData(0xe0ee, fontFamily: _family);
  static const history = IconData(0xe1f4, fontFamily: _family);
  static const hourglass = IconData(0xe295, fontFamily: _family);
  static const house = IconData(0xe0f8, fontFamily: _family);
  static const inbox = IconData(0xe0fa, fontFamily: _family);
  static const info = IconData(0xe0fe, fontFamily: _family);
  static const keyboard = IconData(0xe283, fontFamily: _family);
  static const keyRound = IconData(0xe4a7, fontFamily: _family);
  static const layoutGrid = IconData(0xe104, fontFamily: _family);
  static const layoutList = IconData(0xe1d8, fontFamily: _family);
  static const link2Off = IconData(0xe109, fontFamily: _family);
  static const list = IconData(0xe10b, fontFamily: _family);
  static const lockKeyhole = IconData(0xe535, fontFamily: _family);
  static const lockOpen = IconData(0xe10f, fontFamily: _family);
  static const logOut = IconData(0xe111, fontFamily: _family);
  static const mail = IconData(0xe112, fontFamily: _family);
  static const maximize = IconData(0xe115, fontFamily: _family);
  static const messageCircle = IconData(0xe119, fontFamily: _family);
  static const minimize = IconData(0xe11d, fontFamily: _family);
  static const minus = IconData(0xe11f, fontFamily: _family);
  static const monitor = IconData(0xe120, fontFamily: _family);
  static const mouse = IconData(0xe28d, fontFamily: _family);
  static const network = IconData(0xe128, fontFamily: _family);
  static const pencil = IconData(0xe1f8, fontFamily: _family);
  static const phone = IconData(0xe136, fontFamily: _family);
  static const phoneOff = IconData(0xe13b, fontFamily: _family);
  static const pin = IconData(0xe258, fontFamily: _family);
  static const pinOff = IconData(0xe2b5, fontFamily: _family);
  static const play = IconData(0xe13f, fontFamily: _family);
  static const plus = IconData(0xe140, fontFamily: _family);
  static const printer = IconData(0xe144, fontFamily: _family);
  static const radar = IconData(0xe49b, fontFamily: _family);
  static const refresh = IconData(0xe148, fontFamily: _family);
  static const reply = IconData(0xe229, fontFamily: _family);
  static const rotateCcw = IconData(0xe14b, fontFamily: _family);
  static const rotateCw = IconData(0xe14c, fontFamily: _family);
  static const screenShare = IconData(0xe152, fontFamily: _family);
  static const search = IconData(0xe154, fontFamily: _family);
  static const send = IconData(0xe155, fontFamily: _family);
  static const server = IconData(0xe156, fontFamily: _family);
  static const settings = IconData(0xe157, fontFamily: _family);
  static const shield = IconData(0xe15b, fontFamily: _family);
  static const smartphone = IconData(0xe166, fontFamily: _family);
  static const squareCheck = IconData(0xe55d, fontFamily: _family);
  static const squareTerminal = IconData(0xe209, fontFamily: _family);
  static const star = IconData(0xe179, fontFamily: _family);
  static const starOff = IconData(0xe2af, fontFamily: _family);
  static const tag = IconData(0xe182, fontFamily: _family);
  static const trash = IconData(0xe18d, fontFamily: _family);
  static const triangleAlert = IconData(0xe192, fontFamily: _family);
  static const user = IconData(0xe19e, fontFamily: _family);
  static const users = IconData(0xe1a3, fontFamily: _family);
  static const video = IconData(0xe1a4, fontFamily: _family);
  static const volume = IconData(0xe1aa, fontFamily: _family);
  static const waypoints = IconData(0xe546, fontFamily: _family);
  static const zap = IconData(0xe1b3, fontFamily: _family);
  static const x = IconData(0xe1b1, fontFamily: _family);
}

const kMsHoverDuration = Duration(milliseconds: 140);
const kMsSlideDuration = Duration(milliseconds: 220);
const kMsGrowDuration = Duration(milliseconds: 320);
const kMsCurve = Cubic(.22, .8, .25, 1);

/// The durations above, or none when the system asks for less motion.
Duration msMotion(BuildContext context, Duration duration) =>
    MediaQuery.of(context).disableAnimations ? Duration.zero : duration;

/// Everything that opens over the page: menus, toasts, panels.
BoxDecoration msPanelDecoration(BuildContext context) {
  final colors = MsColors.of(context);
  return BoxDecoration(
    color: colors.center,
    borderRadius: MsRadius.container,
    border: Border.all(color: colors.line),
    boxShadow: [colors.shadow],
  );
}

/// Section title (`titulo-seccion`).
class MsSectionTitle extends StatelessWidget {
  final String text;

  const MsSectionTitle(this.text, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(
            fontSize: 15,
            height: 20 / 15,
            fontWeight: FontWeight.w600,
            color: MsColors.of(context).ink),
      );
}

/// Page title (`titulo-pagina`), one per page.
class MsPageTitle extends StatelessWidget {
  final String text;

  const MsPageTitle(this.text, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: TextStyle(
            fontSize: 24,
            height: 30 / 24,
            letterSpacing: -.48,
            fontWeight: FontWeight.w600,
            color: MsColors.of(context).ink),
      );
}

/// Label of a field (`Campo`): always above it.
class MsFieldLabel extends StatelessWidget {
  final String text;

  const MsFieldLabel(this.text, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w500,
              color: MsColors.of(context).ink),
        ),
      );
}

/// Icon-only button (`Boton` liso). The tooltip is also its name for screen readers.
class MsIconButton extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final bool bordered;

  const MsIconButton(
      {Key? key,
      required this.icon,
      required this.tooltip,
      required this.onPressed,
      this.size = 32,
      this.bordered = false})
      : super(key: key);

  @override
  State<MsIconButton> createState() => _MsIconButtonState();
}

class _MsIconButtonState extends State<MsIconButton> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: InkWell(
          onTap: widget.onPressed,
          onHover: (value) => setState(() => _hover = value),
          onFocusChange: (value) => setState(() => _focus = value),
          borderRadius: MsRadius.piece,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: AnimatedContainer(
            duration: msMotion(context, kMsHoverDuration),
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: _hover ? colors.hover : colors.hover.withOpacity(0),
              borderRadius: MsRadius.piece,
              border: _focus
                  ? Border.all(color: colors.ink, width: 2)
                  : widget.bordered
                      ? Border.all(color: colors.line)
                      : null,
            ),
            child: Icon(widget.icon,
                size: 16, color: _hover ? colors.ink : colors.muted),
          ),
        ),
      ),
    );
  }
}

/// `Interruptor`: turns something on or off right away, with no save button.
class MsSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const MsSwitch({Key? key, required this.value, required this.onChanged})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    final duration = msMotion(context, kMsSlideDuration);
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      child: Opacity(
        opacity: onChanged == null ? .4 : 1,
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          borderRadius: const BorderRadius.all(Radius.circular(999)),
          focusColor: colors.hoverStrong,
          child: AnimatedContainer(
            duration: duration,
            width: 36,
            height: 20,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: value ? colors.brand : colors.brand.withOpacity(0),
              borderRadius: const BorderRadius.all(Radius.circular(999)),
              border:
                  Border.all(color: value ? colors.brand : colors.fieldBorder),
            ),
            child: AnimatedAlign(
              duration: duration,
              curve: kMsCurve,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? colors.onBrand : colors.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Drawn `Casilla`, for the places that handle the tap themselves.
class MsCheckMark extends StatelessWidget {
  final bool selected;

  const MsCheckMark(this.selected, {Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    return Container(
      width: 20,
      height: 20,
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: selected ? colors.brand : colors.center,
        borderRadius: MsRadius.checkbox,
        border: Border.all(color: selected ? colors.brand : colors.fieldBorder),
      ),
      child: selected
          ? Icon(MsIcons.check, size: 14, color: colors.onBrand)
          : null,
    );
  }
}

/// A row with its text on the left and an [MsSwitch] on the right. The whole row can be tapped.
class MsSwitchRow extends StatelessWidget {
  final String text;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Goes right after the text.
  final Widget? suffix;

  const MsSwitchRow(
      {Key? key,
      required this.text,
      required this.value,
      required this.onChanged,
      this.suffix})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = MsColors.of(context);
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!value),
      canRequestFocus: false,
      borderRadius: MsRadius.piece,
      hoverColor: colors.hover,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      text,
                      style: TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          color: onChanged == null ? colors.muted : colors.ink),
                    ),
                  ),
                  if (suffix != null) suffix!,
                ],
              ),
            ),
            const SizedBox(width: 16),
            MsSwitch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
