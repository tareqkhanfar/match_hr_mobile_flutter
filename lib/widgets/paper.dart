import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/theme.dart';

// =============================================================================
// Time-card primitives. One printed card on a desk: sheets, printed labels,
// stamped values, rubber stamps, signature lines. See DESIGN.md.
// =============================================================================

/// The printed card: white sheet, 1px edge, radius 3, no shadow.
class PaperSheet extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double borderWidth;
  const PaperSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
    this.color,
    this.borderColor,
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.sheet,
        borderRadius: BorderRadius.circular(Paper.sheetRadius),
        border: Border.all(color: borderColor ?? p.edge, width: borderWidth),
      ),
      child: child,
    );
  }
}

/// Sheet title with the 1.5px print-blue rule under it.
class SheetHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final double size;
  const SheetHeader(this.title, {super.key, this.trailing, this.size = 18});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Container(
      padding: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.print, width: 1.5))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: size, fontWeight: FontWeight.w700, color: p.ink))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// Screen title, 28/700. Optional subtitle and trailing actions.
class PageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final List<Widget> actions;
  const PageTitle(this.title,
      {super.key, this.subtitle, this.subtitleWidget, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(
            header: true,
            child: Text(title,
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: p.ink)),
          ),
          if (subtitle != null)
            Text(subtitle!, style: TextStyle(fontSize: 13, color: p.muted)),
          if (subtitleWidget != null)
            DefaultTextStyle.merge(
                style: TextStyle(fontSize: 13, color: p.muted),
                child: subtitleWidget!),
        ]),
      ),
      ...actions,
    ]);
  }
}

/// Small printed label (column heads, field labels): 12–13/700 print blue.
class PrintLabel extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;
  const PrintLabel(this.text, {super.key, this.size = 13, this.color});

  @override
  Widget build(BuildContext context) => Text(text,
      style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w700,
          color: color ?? Paper.of(context).print));
}

/// Section heading between sheets: 15/700 ink.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Row(children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(text,
              style: TextStyle(
                  fontSize: 15, fontWeight: FontWeight.w700, color: p.ink)),
        ),
      ),
      if (trailing != null) trailing!,
    ]);
  }
}

/// A value stamped in Courier Prime (times, amounts, counts).
class StampText extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;
  final double tilt; // degrees
  const StampText(this.text,
      {super.key, this.size = 16, this.color, this.tilt = 0});

  @override
  Widget build(BuildContext context) {
    final t = Text(text,
        textDirection: TextDirection.ltr,
        style: Paper.stamp(size: size, color: color ?? Paper.of(context).stamp));
    if (tilt == 0) return t;
    return Transform.rotate(angle: tilt * math.pi / 180, child: t);
  }
}

/// Deterministic small tilt (−3°..+3°) so the same row always lands the same.
double inkTilt(Object? seed, {double max = 3}) {
  final h = (seed?.toString() ?? '').codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0x7fffffff);
  return ((h % 1000) / 1000 * 2 - 1) * max;
}

/// Rotated, bordered rubber stamp: موافق / مرفوض / إجازة / مدفوع ...
class InkStamp extends StatelessWidget {
  final String label;
  final Color color;
  final double tilt;
  final double fontSize;
  final double border;
  final double hPad;
  const InkStamp(this.label,
      {super.key,
      required this.color,
      this.tilt = -4,
      this.fontSize = 13,
      this.border = 2,
      this.hPad = 8});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: tilt * math.pi / 180,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 1),
        decoration: BoxDecoration(border: Border.all(color: color, width: border)),
        child: Text(label,
            maxLines: 1,
            style: TextStyle(
                fontSize: fontSize, fontWeight: FontWeight.w700, color: color)),
      ),
    );
  }
}

/// Pending approval: the approver's name over a dotted signature line.
class SignatureLine extends StatelessWidget {
  final String name;
  final String caption;
  final double width;
  const SignatureLine(
      {super.key, required this.name, required this.caption, this.width = 84});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return SizedBox(
      width: width,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: p.pending)),
        DottedLine(color: p.dots),
        Text(caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: p.muted)),
      ]),
    );
  }
}

/// Horizontal dotted rule (leader / signature line).
class DottedLine extends StatelessWidget {
  final Color? color;
  final double thickness;
  const DottedLine({super.key, this.color, this.thickness = 2});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: thickness,
        width: double.infinity,
        child: CustomPaint(
            painter: _DotsPainter(color ?? Paper.of(context).dots, thickness)),
      );
}

class _DotsPainter extends CustomPainter {
  final Color color;
  final double t;
  _DotsPainter(this.color, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (double x = 0; x < size.width; x += t * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, t, t), paint);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter o) => o.color != color || o.t != t;
}

/// Dashed empty box: a slot waiting to be stamped.
class DashedBox extends StatelessWidget {
  final double width, height;
  final Color? color;
  const DashedBox({super.key, this.width = 58, this.height = 22, this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
          painter: _DashPainter(color ?? Paper.of(context).faint)));
}

class _DashPainter extends CustomPainter {
  final Color color;
  _DashPainter(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const dash = 4.0, gap = 3.0;
    void line(Offset a, Offset b) {
      final len = (b - a).distance;
      final dir = (b - a) / len;
      for (double d = 0; d < len; d += dash + gap) {
        canvas.drawLine(a + dir * d, a + dir * math.min(d + dash, len), paint);
      }
    }

    final r = Rect.fromLTWH(.75, .75, s.width - 1.5, s.height - 1.5);
    line(r.topLeft, r.topRight);
    line(r.topRight, r.bottomRight);
    line(r.bottomRight, r.bottomLeft);
    line(r.bottomLeft, r.topLeft);
  }

  @override
  bool shouldRepaint(_DashPainter o) => o.color != color;
}

/// "Label ........ 4,200.00" — payslip and ledger rows.
class LeaderRow extends StatelessWidget {
  final Widget label;
  final String value;
  final Color? valueColor;
  final VoidCallback? onTap;
  final double minHeight;
  const LeaderRow(
      {super.key,
      required this.label,
      required this.value,
      this.valueColor,
      this.onTap,
      this.minHeight = 32});

  factory LeaderRow.text(String label,
          {Key? key,
          required String value,
          Color? valueColor,
          VoidCallback? onTap,
          double minHeight = 32}) =>
      LeaderRow(
          key: key,
          label: Text(label, style: const TextStyle(fontSize: 15)),
          value: value,
          valueColor: valueColor,
          onTap: onTap,
          minHeight: minHeight);

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Flexible(flex: 0, child: label),
        const SizedBox(width: 6),
        Expanded(
            child: Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: DottedLine(color: p.edge))),
        const SizedBox(width: 6),
        StampText(value, size: 15, color: valueColor ?? p.ink),
      ]),
    );
    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

/// DD | MM | YYYY boxes. Always LTR, stamped digits.
class DateBoxes extends StatelessWidget {
  final DateTime? date;
  final VoidCallback? onTap;
  final String semanticLabel;
  final bool error;
  const DateBoxes(
      {super.key,
      required this.date,
      required this.semanticLabel,
      this.onTap,
      this.error = false});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final c = error ? p.reject : p.ink;
    Widget box(String s, {int flex = 0, double? w}) {
      final child = Container(
        width: w,
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border.all(color: c, width: 1.5)),
        child: StampText(s, size: 17, color: date == null ? p.faint : p.stamp),
      );
      return flex > 0 ? Expanded(child: child) : child;
    }

    final d = date;
    return Semantics(
      button: true,
      label: semanticLabel,
      value: d == null ? null : '${d.day}/${d.month}/${d.year}',
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(children: [
              box(d == null ? 'DD' : d.day.toString().padLeft(2, '0'), w: 40),
              const SizedBox(width: 4),
              box(d == null ? 'MM' : d.month.toString().padLeft(2, '0'), w: 40),
              const SizedBox(width: 4),
              box(d == null ? 'YYYY' : '${d.year}', flex: 1),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Square box with an ink tick, for radio-like and checkbox-like choices.
class TickBox extends StatelessWidget {
  final bool checked;
  final double size;
  const TickBox({super.key, required this.checked, this.size = 22});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _TickPainter(checked, p.ink, p.stamp)),
    );
  }
}

class _TickPainter extends CustomPainter {
  final bool on;
  final Color box, ink;
  _TickPainter(this.on, this.box, this.ink);

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(1, 1, s.width - 2, s.height - 2), const Radius.circular(2)),
        Paint()
          ..color = box
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    if (!on) return;
    final k = s.width / 22;
    final path = Path()
      ..moveTo(4 * k, 11.5 * k)
      ..lineTo(9 * k, 16.5 * k)
      ..lineTo(20 * k, 2 * k);
    canvas.drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * k
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_TickPainter o) => o.on != on || o.ink != ink || o.box != box;
}

/// Ruled row with a tick box: used for single choice lists inside a form.
class TickRow extends StatelessWidget {
  final String label;
  final bool checked;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool radio;
  final bool last;
  const TickRow(
      {super.key,
      required this.label,
      required this.checked,
      required this.onTap,
      this.trailing,
      this.radio = true,
      this.last = false});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: radio,
      checked: checked,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
              border: last ? null : Border(bottom: BorderSide(color: p.rule))),
          child: Row(children: [
            TickBox(checked: checked),
            const SizedBox(width: 12),
            Expanded(
                child: ExcludeSemantics(
                    child: Text(label, style: const TextStyle(fontSize: 16)))),
            if (trailing != null) trailing!,
          ]),
        ),
      ),
    );
  }
}

/// The round rubber stamp button for check-in / check-out.
class RubberStampButton extends StatelessWidget {
  final String label;
  final String time;
  final Color color;
  final VoidCallback? onPressed;
  final bool busy;
  final double size;
  const RubberStampButton(
      {super.key,
      required this.label,
      required this.time,
      required this.color,
      required this.onPressed,
      this.busy = false,
      this.size = 120});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Semantics(
      button: true,
      label: '$label $time',
      enabled: onPressed != null && !busy,
      child: Material(
        color: p.sheet,
        shape: CircleBorder(side: BorderSide(color: color, width: 3)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: busy ? null : onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: CustomPaint(
                painter: _DashedCirclePainter(color),
                child: Center(
                  child: busy
                      ? SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: color))
                      : ExcludeSemantics(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: color)),
                                const SizedBox(height: 2),
                                StampText(time, size: 18, color: color),
                              ]),
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  final Color color;
  _DashedCirclePainter(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width / 2 - 1;
    final c = Offset(s.width / 2, s.height / 2);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const segs = 40;
    for (var i = 0; i < segs; i++) {
      final a = i * 2 * math.pi / segs;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), a,
          math.pi / segs, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter o) => o.color != color;
}

/// Bordered "‹ December 2026 ›" control.
class MonthSwitcher extends StatelessWidget {
  final String label;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final String prevLabel, nextLabel;
  const MonthSwitcher(
      {super.key,
      required this.label,
      required this.onPrev,
      required this.onNext,
      required this.prevLabel,
      required this.nextLabel});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    Widget btn(IconData icon, VoidCallback? on, String tip) => IconButton(
          onPressed: on,
          tooltip: tip,
          icon: Icon(icon, size: 20),
          color: p.print,
          disabledColor: p.edge,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
          padding: EdgeInsets.zero,
        );
    return Container(
      decoration: BoxDecoration(border: Border.all(color: p.print, width: 1.5)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        // chevron_left/right mirror themselves in RTL.
        btn(Icons.chevron_left, onPrev, prevLabel),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 92),
          child: Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: p.print)),
        ),
        btn(Icons.chevron_right, onNext, nextLabel),
      ]),
    );
  }
}

/// Underlined filter tabs on the desk (requests, tasks, overtime …).
class FilterTabs<T> extends StatelessWidget {
  final List<(T, String)> tabs;
  final T selected;
  final ValueChanged<T> onSelect;
  const FilterTabs(
      {super.key,
      required this.tabs,
      required this.selected,
      required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Container(
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.edge, width: 1.5))),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final t in tabs)
            Semantics(
              selected: t.$1 == selected,
              button: true,
              child: InkWell(
                onTap: () => onSelect(t.$1),
                child: Container(
                  height: 44,
                  margin: const EdgeInsetsDirectional.only(end: 18),
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      border: Border(
                          bottom: BorderSide(
                              color: t.$1 == selected
                                  ? p.ink
                                  : Colors.transparent,
                              width: 3))),
                  child: Text(t.$2,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: t.$1 == selected ? p.ink : p.muted)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// A row inside a sheet with ruled bottom edge; the basic list row.
class RuledRow extends StatelessWidget {
  final Widget child;
  final bool last;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  const RuledRow(
      {super.key,
      required this.child,
      this.last = false,
      this.onTap,
      this.padding = const EdgeInsets.symmetric(vertical: 12)});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final row = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: padding,
      decoration: BoxDecoration(
          border:
              last ? null : Border(bottom: BorderSide(color: p.rule, width: 1))),
      child: child,
    );
    return onTap == null ? row : InkWell(onTap: onTap, child: row);
  }
}

/// Small caption line under a title (meta: date, project …).
class MetaText extends StatelessWidget {
  final String text;
  final Color? color;
  const MetaText(this.text, {super.key, this.color});
  @override
  Widget build(BuildContext context) => Text(text,
      style: TextStyle(fontSize: 13, color: color ?? Paper.of(context).muted));
}

/// Label above a value in a facts block: PrintLabel then 16/600 ink value.
class FactBlock extends StatelessWidget {
  final String label;
  final String value;
  final bool stamped;
  const FactBlock(this.label, this.value, {super.key, this.stamped = false});
  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      PrintLabel(label, size: 12),
      const SizedBox(height: 2),
      stamped
          ? StampText(value, size: 17, color: p.stamp)
          : Text(value,
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, color: p.ink)),
    ]);
  }
}

/// Grouped list inside a sheet: rows of min 50 with ruled separators.
class SheetList extends StatelessWidget {
  final List<Widget> children;
  const SheetList({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      rows.add(children[i]);
      if (i < children.length - 1) {
        rows.add(Divider(height: 1, thickness: 1, color: p.rule));
      }
    }
    return PaperSheet(
        padding: EdgeInsets.zero, child: Column(children: rows));
  }
}

class SheetListTile extends StatelessWidget {
  final String title;
  final String? value;
  final Color? titleColor;
  final VoidCallback? onTap;
  final bool chevron;
  final Widget? trailing;
  const SheetListTile(
      {super.key,
      required this.title,
      this.value,
      this.titleColor,
      this.onTap,
      this.chevron = true,
      this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(children: [
          Expanded(
              child: Text(title,
                  style: TextStyle(fontSize: 16, color: titleColor ?? p.ink))),
          if (value != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: Text(value!, style: TextStyle(fontSize: 15, color: p.muted)),
            ),
          if (trailing != null) trailing!,
          if (chevron && onTap != null && trailing == null)
            Icon(Icons.chevron_right, size: 20, color: p.faint),
        ]),
      ),
    );
  }
}

/// Small caption above a grouped list (iOS settings style).
class GroupCaption extends StatelessWidget {
  final String text;
  const GroupCaption(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
        child: Text(text,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Paper.of(context).muted)),
      );
}

/// Square ink count badge on an icon button.
class CountBadge extends StatelessWidget {
  final Widget child;
  final int count;
  final Color? color;
  const CountBadge(
      {super.key, required this.child, required this.count, this.color});

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    final p = Paper.of(context);
    return Stack(clipBehavior: Clip.none, children: [
      child,
      PositionedDirectional(
        top: 5,
        end: 3,
        child: IgnorePointer(
          child: Container(
            constraints: const BoxConstraints(minWidth: 17),
            height: 17,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            color: color ?? p.ink,
            child: Text(count > 99 ? '99+' : '$count',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1,
                    color: p.sheet)),
          ),
        ),
      ),
    ]);
  }
}

/// Empty sheet message: what is missing and what to do.
class PaperEmpty extends StatelessWidget {
  final String title;
  final String? hint;
  const PaperEmpty({super.key, required this.title, this.hint});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 8),
      child: Column(children: [
        Text(title,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, color: p.ink)),
        if (hint != null) ...[
          const SizedBox(height: 4),
          Text(hint!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: p.muted)),
        ],
      ]),
    );
  }
}

/// A thin full-width loading line instead of a spinner in the middle.
class PaperLoading extends StatelessWidget {
  const PaperLoading({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
            child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Paper.of(context).print))),
      );
}

// ── Line icons (24 grid, 1.8 stroke) — same drawings as the design boards ──

class LineIcons {
  static const card = 'M4 4h16v16H4zM8 9h8M8 13h8M8 17h4';
  static const month = 'M3 6h18v15H3zM3 10h18M8 3v5M16 3v5';
  static const requests = 'M6 4h12v17H6zM9 2h6v4H9zM9 11h6M9 15h4';
  static const salary =
      'M3 6h18v12H3zM12 9.5a2.5 2.5 0 1 1 0 5a2.5 2.5 0 1 1 0-5M6.5 12h.01M17.5 12h.01';
  static const account =
      'M12 4a4 4 0 1 1 0 8a4 4 0 1 1 0-8M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6';
  static const tasks = 'M4 4h16v16H4zM8 12l3 3 5-6';
  static const bell = 'M6 16v-5a6 6 0 0 1 12 0v5l2 2H4zM10 21h4';
  static const plus = 'M12 5v14M5 12h14';
  static const nfc = 'M7 7a7 7 0 0 1 0 10M10.5 9a4 4 0 0 1 0 6M14 4.5a10.5 10.5 0 0 1 0 15';
}

class LineIcon extends StatelessWidget {
  final String path;
  final double size;
  final Color? color;
  final double stroke;
  const LineIcon(this.path,
      {super.key, this.size = 22, this.color, this.stroke = 1.8});

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Paper.of(context).ink;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LinePainter(path, c, stroke)),
    );
  }
}

class _LinePainter extends CustomPainter {
  final String d;
  final Color color;
  final double stroke;
  _LinePainter(this.d, this.color, this.stroke);

  static final _cache = <String, Path>{};

  @override
  void paint(Canvas canvas, Size size) {
    final path = _cache.putIfAbsent(d, () => _parseSvgPath(d));
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinePainter o) =>
      o.d != d || o.color != color || o.stroke != stroke;
}

/// Minimal SVG path parser: M L H V C S A Z, absolute and relative, with
/// implicit command repetition. Enough for the line icons above.
Path _parseSvgPath(String d) {
  final tokens = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)')
      .allMatches(d)
      .map((m) => m.group(0)!)
      .toList();
  final path = Path();
  var i = 0;
  var cmd = '';
  var cur = Offset.zero, start = Offset.zero;
  Offset? lastCtrl;
  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (isCmd(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    final base = rel ? cur : Offset.zero;
    switch (cmd.toUpperCase()) {
      case 'M':
        cur = base + Offset(n(), n());
        start = cur;
        path.moveTo(cur.dx, cur.dy);
        cmd = rel ? 'l' : 'L';
        lastCtrl = null;
        break;
      case 'L':
        cur = base + Offset(n(), n());
        path.lineTo(cur.dx, cur.dy);
        lastCtrl = null;
        break;
      case 'H':
        cur = Offset((rel ? cur.dx : 0) + n(), cur.dy);
        path.lineTo(cur.dx, cur.dy);
        lastCtrl = null;
        break;
      case 'V':
        cur = Offset(cur.dx, (rel ? cur.dy : 0) + n());
        path.lineTo(cur.dx, cur.dy);
        lastCtrl = null;
        break;
      case 'C':
        final c1 = base + Offset(n(), n());
        final c2 = base + Offset(n(), n());
        final e = base + Offset(n(), n());
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
        lastCtrl = c2;
        cur = e;
        break;
      case 'S':
        final c1 = lastCtrl == null ? cur : cur * 2 - lastCtrl;
        final c2 = base + Offset(n(), n());
        final e = base + Offset(n(), n());
        path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, e.dx, e.dy);
        lastCtrl = c2;
        cur = e;
        break;
      case 'A':
        final rx = n(), ry = n(), rot = n();
        final large = n() != 0, sweep = n() != 0;
        final e = base + Offset(n(), n());
        path.arcToPoint(e,
            radius: Radius.elliptical(rx, ry),
            rotation: rot,
            largeArc: large,
            clockwise: sweep);
        cur = e;
        lastCtrl = null;
        break;
      case 'Z':
        path.close();
        cur = start;
        lastCtrl = null;
        break;
      default:
        i++; // unsupported token: skip
    }
  }
  return path;
}

// ── Adaptive bottom navigation ──────────────────────────────────────────────

class PaperTab {
  final String key;
  final String label;
  final String icon;
  final int badge;
  const PaperTab(this.key, this.label, this.icon, {this.badge = 0});
}

/// iOS: index-card tabs hanging from an ink rule.
/// Android: Material 3 NavigationBar with an ink indicator.
class PaperTabBar extends StatelessWidget {
  final List<PaperTab> tabs;
  final int index;
  final ValueChanged<int> onTap;
  const PaperTabBar(
      {super.key, required this.tabs, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Paper.of(context);
    final platform = Theme.of(context).platform;
    final isCupertino =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;

    if (!isCupertino) {
      return NavigationBar(
        selectedIndex: index,
        onDestinationSelected: onTap,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (var i = 0; i < tabs.length; i++)
            NavigationDestination(
              icon: LineIcon(tabs[i].icon, size: 24, color: p.muted),
              selectedIcon: LineIcon(tabs[i].icon, size: 24, color: p.desk),
              label: tabs[i].label,
            ),
        ],
      );
    }

    final bottom = MediaQuery.paddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
          color: p.desk, border: Border(top: BorderSide(color: p.ink, width: 1.5))),
      padding: EdgeInsets.fromLTRB(10, 0, 10, bottom > 0 ? bottom - 8 : 8),
      child: SizedBox(
        height: 58,
        child: Row(children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(child: _indexTab(context, p, i)),
        ]),
      ),
    );
  }

  Widget _indexTab(BuildContext context, PaperColors p, int i) {
    final on = i == index;
    final t = tabs[i];
    final content = Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      LineIcon(t.icon, size: 22, color: on ? p.ink : p.muted),
      const SizedBox(height: 2),
      Text(t.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              fontSize: 12,
              fontWeight: on ? FontWeight.w700 : FontWeight.w600,
              color: on ? p.ink : p.muted)),
    ]);
    return Semantics(
      selected: on,
      button: true,
      label: t.label,
      child: InkWell(
        onTap: () => onTap(i),
        child: ExcludeSemantics(
          child: on
              ? Transform.translate(
                  offset: const Offset(0, -1.5),
                  child: CustomPaint(
                    painter: _IndexTabPainter(p.sheet, p.ink),
                    child: content,
                  ),
                )
              : content,
        ),
      ),
    );
  }
}

class _IndexTabPainter extends CustomPainter {
  final Color fill, line;
  _IndexTabPainter(this.fill, this.line);

  @override
  void paint(Canvas canvas, Size s) {
    const r = 8.0, w = 1.5;
    final shape = Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w / 2, s.height - r)
      ..quadraticBezierTo(w / 2, s.height - w / 2, r, s.height - w / 2)
      ..lineTo(s.width - r, s.height - w / 2)
      ..quadraticBezierTo(
          s.width - w / 2, s.height - w / 2, s.width - w / 2, s.height - r)
      ..lineTo(s.width - w / 2, 0);
    canvas.drawPath(Path.from(shape)..close(), Paint()..color = fill);
    canvas.drawPath(
        shape,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = w);
  }

  @override
  bool shouldRepaint(_IndexTabPainter o) => o.fill != fill || o.line != line;
}
