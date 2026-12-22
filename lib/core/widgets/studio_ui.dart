import 'package:flutter/material.dart';
import '../../app.dart';

class StudioLayout {
  static EdgeInsets pagePadding(double maxWidth) {
    if (maxWidth < 600) {
      return const EdgeInsets.fromLTRB(16, 20, 16, 48);
    }
    if (maxWidth < 880) {
      return const EdgeInsets.fromLTRB(24, 26, 24, 52);
    }
    return const EdgeInsets.fromLTRB(32, 32, 32, 56);
  }

  static EdgeInsets pagePaddingOf(BuildContext context) {
    return pagePadding(MediaQuery.sizeOf(context).width);
  }
}

enum StudioTagTone { neutral, primary, success, warning, danger }

/// Theme-aware metadata & status pill that adapts cleanly in Light and Dark mode.
class StudioTagPill extends StatelessWidget {
  final String label;
  final StudioTagTone tone;
  final IconData? icon;
  final bool mono;

  const StudioTagPill({
    super.key,
    required this.label,
    this.tone = StudioTagTone.neutral,
    this.icon,
    this.mono = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = AppColors.accentOf(context);
    final muted = AppColors.mutedOf(context);

    final (Color bg, Color border, Color fg) = switch (tone) {
      StudioTagTone.neutral => (
          isDark ? AppColors.darkCanvas : AppColors.canvas,
          theme.dividerColor,
          muted,
        ),
      StudioTagTone.primary => (
          AppColors.softBgOf(context, accent),
          AppColors.softBorderOf(context, accent),
          accent,
        ),
      StudioTagTone.success => (
          AppColors.softBgOf(context, AppColors.success),
          AppColors.softBorderOf(context, AppColors.success),
          AppColors.success,
        ),
      StudioTagTone.warning => (
          AppColors.softBgOf(context, AppColors.warning),
          AppColors.softBorderOf(context, AppColors.warning),
          AppColors.warning,
        ),
      StudioTagTone.danger => (
          AppColors.softBgOf(context, AppColors.danger),
          AppColors.softBorderOf(context, AppColors.danger),
          AppColors.danger,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.5, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: fg),
            const SizedBox(width: 4.5),
          ],
          Text(
            label,
            style: mono
                ? AppColors.mono(fontSize: 11, fontWeight: FontWeight.w600, color: fg)
                : TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg),
          ),
        ],
      ),
    );
  }
}

/// Multi-select crisp pill bar (replaces Material FilterChip checkmark bloat).
class StudioMultiFilterBar<T> extends StatelessWidget {
  final List<(T, String)> items;
  final Set<T> selectedValues;
  final ValueChanged<T> onToggle;
  final Widget? leading;

  const StudioMultiFilterBar({
    super.key,
    required this.items,
    required this.selectedValues,
    required this.onToggle,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (leading != null) leading!,
        for (final (val, label) in items)
          _StudioFilterPill(
            label: label,
            selected: selectedValues.contains(val),
            onTap: () => onToggle(val),
          ),
      ],
    );
  }
}

/// Compact Studio search bar with clear button.
class StudioSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  const StudioSearchField({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return TextField(
          controller: controller,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 13.5),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(fontSize: 13.5, color: muted),
            isDense: true,
            prefixIcon: Icon(Icons.search_rounded, size: 18, color: muted),
            prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: Icon(Icons.close_rounded, size: 16, color: muted),
                    onPressed: () {
                      controller.clear();
                      onChanged('');
                    },
                  ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        );
      },
    );
  }
}

/// Unified Studio empty-state card.
class StudioEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const StudioEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppColors.mutedOf(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.canvasOf(context),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Icon(icon, size: 22, color: muted),
            ),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class StudioSegment<T> {
  final T value;
  final String label;
  final IconData? icon;

  const StudioSegment({
    required this.value,
    required this.label,
    this.icon,
  });
}

/// Linear-style compact recessed segmented control without Material checkmark bloat.
class StudioSegmentedControl<T> extends StatelessWidget {
  final List<StudioSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  const StudioSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final trackBg = isDark ? AppColors.darkSidebar : AppColors.sidebar;
    final activeBg = isDark ? AppColors.darkSurface : AppColors.surface;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;
    final activeFg = isDark ? AppColors.darkInk : AppColors.ink;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final seg in segments)
            _SegmentButton(
              label: seg.label,
              icon: seg.icon,
              active: seg.value == selected,
              activeBg: activeBg,
              activeFg: activeFg,
              muted: muted,
              borderColor: theme.dividerColor,
              onTap: () => onChanged(seg.value),
            ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final bool active;
  final Color activeBg;
  final Color activeFg;
  final Color muted;
  final Color borderColor;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.active,
    required this.activeBg,
    required this.activeFg,
    required this.muted,
    required this.borderColor,
    required this.onTap,
  });

  @override
  State<_SegmentButton> createState() => _SegmentButtonState();
}

class _SegmentButtonState extends State<_SegmentButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: widget.active ? widget.activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(6.5),
            border: Border.all(
              color: widget.active ? widget.borderColor : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 14,
                  color: widget.active
                      ? widget.activeFg
                      : (_hovered ? widget.activeFg : widget.muted),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
                  color: widget.active
                      ? widget.activeFg
                      : (_hovered ? widget.activeFg : widget.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quiet filter pill row (replaces stock Material ChoiceChips).
class StudioFilterBar<T> extends StatelessWidget {
  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final Widget? trailing;

  const StudioFilterBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (val, label) in items)
          _StudioFilterPill(
            label: label,
            selected: val == selected,
            onTap: () => onSelected(val),
          ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _StudioFilterPill extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StudioFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_StudioFilterPill> createState() => _StudioFilterPillState();
}

class _StudioFilterPillState extends State<_StudioFilterPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.primaryDark : AppColors.primary;
    final hoverBg = isDark ? AppColors.darkHover : AppColors.hover;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    final bg = widget.selected
        ? (isDark ? AppColors.primaryDark.withValues(alpha: 0.14) : AppColors.primarySoft)
        : (_hovered ? hoverBg : Colors.transparent);
    final border = widget.selected
        ? (isDark ? AppColors.primaryDark.withValues(alpha: 0.35) : AppColors.primaryBorder)
        : theme.dividerColor;
    final fg = widget.selected
        ? accent
        : (_hovered ? theme.colorScheme.onSurface : muted);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: border),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive list row with smooth desktop hover tint.
class StudioHoverRow extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const StudioHoverRow({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
  });

  @override
  State<StudioHoverRow> createState() => _StudioHoverRowState();
}

class _StudioHoverRowState extends State<StudioHoverRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hoverColor = isDark ? AppColors.darkHover : AppColors.hover;

    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          color: _hovered && widget.onTap != null ? hoverColor : Colors.transparent,
          padding: widget.padding,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Quiet toggle pill (e.g. "Overdue only").
class StudioTogglePill extends StatefulWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final ValueChanged<bool> onChanged;

  const StudioTogglePill({
    super.key,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onChanged,
  });

  @override
  State<StudioTogglePill> createState() => _StudioTogglePillState();
}

class _StudioTogglePillState extends State<StudioTogglePill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkMuted : AppColors.muted;

    final bg = widget.selected
        ? widget.activeColor.withValues(alpha: isDark ? 0.18 : 0.12)
        : (_hovered ? (isDark ? AppColors.darkHover : AppColors.hover) : Colors.transparent);
    final border = widget.selected
        ? widget.activeColor.withValues(alpha: 0.4)
        : theme.dividerColor;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () => widget.onChanged(!widget.selected),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.selected ? widget.activeColor : muted.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: widget.selected ? FontWeight.w600 : FontWeight.w500,
                  color: widget.selected ? widget.activeColor : muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Crisp vector merged Himalayan peaks + ECG heartbeat pulse + medical cross emblem.
class CeeBrandMark extends StatelessWidget {
  const CeeBrandMark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CeeBrandMarkPainter()),
    );
  }
}

class _CeeBrandMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final bgRRect = RRect.fromRectAndRadius(rect, Radius.circular(14.5 * s));

    // Background teal gradient
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF118A7E), Color(0xFF094A45)],
      ).createShader(rect);
    canvas.drawRRect(bgRRect, bgPaint);

    // Subtle luminous inner edge
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1 * s
      ..color = const Color(0x2E99F6E4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(1.0 * s, 1.0 * s, 62.0 * s, 62.0 * s),
        Radius.circular(13.6 * s),
      ),
      borderPaint,
    );

    // Soft Himalayan mountain gradient fill under the merged ECG peaks
    final mtnPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xA05EEAD4), Color(0x0014B8A6)],
      ).createShader(Rect.fromLTWH(0, 14.0 * s, size.width, 30.0 * s));

    final leftFill = Path()
      ..moveTo(11.5 * s, 43.0 * s)
      ..lineTo(18.5 * s, 29.0 * s)
      ..lineTo(24.0 * s, 43.0 * s)
      ..close();
    canvas.drawPath(leftFill, mtnPaint);

    final mainFill = Path()
      ..moveTo(24.5 * s, 43.0 * s)
      ..lineTo(32.0 * s, 14.0 * s)
      ..lineTo(39.5 * s, 43.0 * s)
      ..close();
    canvas.drawPath(mainFill, mtnPaint);

    final rightFill = Path()
      ..moveTo(41.5 * s, 43.0 * s)
      ..lineTo(46.5 * s, 30.5 * s)
      ..lineTo(52.2 * s, 43.0 * s)
      ..close();
    canvas.drawPath(rightFill, mtnPaint);

    // Faceted snow-cap highlight on the main Everest peak
    final snowLeft = Path()
      ..moveTo(32.0 * s, 14.0 * s)
      ..lineTo(28.0 * s, 29.5 * s)
      ..lineTo(32.0 * s, 26.5 * s)
      ..close();
    canvas.drawPath(snowLeft, Paint()..color = const Color(0x91FFFFFF));

    final snowRight = Path()
      ..moveTo(32.0 * s, 14.0 * s)
      ..lineTo(32.0 * s, 26.5 * s)
      ..lineTo(36.0 * s, 29.5 * s)
      ..close();
    canvas.drawPath(snowRight, Paint()..color = const Color(0x4B99F6E4));

    // Unified continuous Himalayan peaks + ECG heartbeat waveform
    final pulsePath = Path()
      ..moveTo(7.0 * s, 43.0 * s)
      ..lineTo(11.5 * s, 43.0 * s)
      ..lineTo(18.5 * s, 29.0 * s)
      ..lineTo(24.0 * s, 46.8 * s)
      ..lineTo(32.0 * s, 14.0 * s)
      ..lineTo(40.0 * s, 51.0 * s)
      ..lineTo(46.5 * s, 30.5 * s)
      ..lineTo(52.2 * s, 43.0 * s)
      ..lineTo(57.0 * s, 43.0 * s);
    final pulsePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.9 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    canvas.drawPath(pulsePath, pulsePaint);

    // Crisp mint medical cross (+) badge in upper-right sky
    final crossPaint = Paint()..color = const Color(0xFF5EEAD4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(48.0 * s, 11.2 * s, 3.4 * s, 11.2 * s),
        Radius.circular(1.1 * s),
      ),
      crossPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(44.1 * s, 15.1 * s, 11.2 * s, 3.4 * s),
        Radius.circular(1.1 * s),
      ),
      crossPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
