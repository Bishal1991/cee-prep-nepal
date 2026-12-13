import 'package:flutter/material.dart';
import '../../app.dart';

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
