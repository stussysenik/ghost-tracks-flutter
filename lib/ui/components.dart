/// Dumb presentational surfaces: props in, intents out. No routing, grading,
/// or billing decisions live here. All colors/spacing resolve from tokens.

import 'package:flutter/material.dart';

import '../domain/neighborhood.dart';
import '../domain/shape.dart';
import '../logic/grading.dart';
import '../state/generation.dart';
import '../theme/tokens.dart';

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = GhostButtonVariant.secondary,
    this.enabled = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final GhostButtonVariant variant;
  final bool enabled;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    final primary = variant == GhostButtonVariant.primary;
    final flat = variant == GhostButtonVariant.chromeless;
    final fg = primary ? p.ink : flat ? p.muted : p.text;
    final bg = primary
        ? p.line
        : flat
            ? Colors.transparent
            : p.surfaceAlt;
    return SizedBox(
      height: compact ? 34 : 46,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: 0.4),
          disabledForegroundColor: fg.withValues(alpha: 0.5),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(GhostRadius.md),
            side: primary || flat
                ? BorderSide.none
                : BorderSide(color: p.hairline, width: 1),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? GhostSpace.sm : GhostSpace.md,
          ),
          textStyle: TextStyle(
            fontSize: compact ? GhostFont.caption : GhostFont.body,
            fontWeight: primary ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
        onPressed: enabled ? onPressed : null,
        child: Text(label, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

enum GhostButtonVariant { primary, secondary, chromeless }

class GhostChip extends StatelessWidget {
  const GhostChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(
          horizontal: GhostSpace.md,
          vertical: GhostSpace.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? p.line : p.surfaceAlt,
          borderRadius: BorderRadius.circular(GhostRadius.lg),
          border: Border.all(
            color: selected ? p.line : p.hairline,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: GhostFont.caption,
            fontWeight: FontWeight.w700,
            color: selected ? p.ink : p.text,
          ),
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: GhostFont.micro,
        letterSpacing: 1.1,
        fontWeight: FontWeight.w700,
        color: p.muted,
      ),
    );
  }
}

class ModeSwitcher extends StatelessWidget {
  const ModeSwitcher({
    super.key,
    required this.mode,
    required this.onChange,
  });

  final GenMode mode;
  final ValueChanged<GenMode> onChange;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    final labels = {
      GenMode.generate: 'Generate',
      GenMode.describe: 'Describe',
      GenMode.draw: 'Draw',
    };
    return Container(
      padding: const EdgeInsets.all(GhostSpace.xs),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(GhostRadius.sheet),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: GenMode.values.map((m) {
          final active = m == mode;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChange(m),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                padding: const EdgeInsets.symmetric(vertical: GhostSpace.sm),
                decoration: BoxDecoration(
                  color: active ? p.line : Colors.transparent,
                  borderRadius: BorderRadius.circular(GhostRadius.sheet),
                ),
                child: Text(
                  labels[m]!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: GhostFont.caption,
                    fontWeight: FontWeight.w700,
                    color: active ? p.ink : p.muted,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class SportPicker extends StatelessWidget {
  const SportPicker({
    super.key,
    required this.selected,
    required this.onSelect,
  });

  final Sport selected;
  final ValueChanged<Sport> onSelect;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: GhostSpace.sm,
        runSpacing: GhostSpace.sm,
        children: Sport.values.map((sport) {
          final profile = sportProfiles[sport]!;
          return GhostChip(
            label: '${profile.icon} ${profile.label}',
            selected: sport == selected,
            onTap: () => onSelect(sport),
          );
        }).toList(),
      );
}

class NeighborhoodPicker extends StatelessWidget {
  const NeighborhoodPicker({
    super.key,
    required this.neighborhoods,
    required this.selected,
    required this.onSelect,
  });

  final List<Neighborhood> neighborhoods;
  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: GhostSpace.sm,
        runSpacing: GhostSpace.sm,
        children: neighborhoods
            .map((n) => GhostChip(
                  label: '${n.icon} ${n.label}',
                  selected: n.slug == selected,
                  onTap: () => onSelect(n.slug),
                ))
            .toList(),
      );
}

class GhostTextField extends StatelessWidget {
  const GhostTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.onSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback? onSubmitted;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return TextField(
      controller: controller,
      enabled: enabled,
      onSubmitted: (_) => onSubmitted?.call(),
      style: TextStyle(fontSize: GhostFont.body, color: p.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(fontSize: GhostFont.body, color: p.muted),
        filled: true,
        fillColor: p.surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: GhostSpace.md,
          vertical: GhostSpace.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GhostRadius.md),
          borderSide: BorderSide(color: p.hairline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GhostRadius.md),
          borderSide: BorderSide(color: p.hairline, width: 1),
        ),
      ),
    );
  }
}

class Badge extends StatelessWidget {
  const Badge({super.key, required this.label, required this.tone});
  final String label;
  final GradeTone tone;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    final color = switch (tone) {
      GradeTone.good => p.line,
      GradeTone.warn => p.warn,
      GradeTone.bad => p.danger,
      GradeTone.neutral => p.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: GhostSpace.sm,
        vertical: GhostSpace.xs,
      ),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(GhostRadius.sm),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: GhostFont.caption,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Renders the three honest-grading badges. Never rounds measured truth.
class Grades extends StatelessWidget {
  const Grades({super.key, required this.grades});
  final RouteGrades grades;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: GhostSpace.sm,
        runSpacing: GhostSpace.sm,
        children: [
          Badge(label: grades.loop.label, tone: grades.loop.tone),
          Badge(label: grades.distance.label, tone: grades.distance.tone),
          Badge(label: grades.repeat.label, tone: grades.repeat.tone),
        ],
      );
}

class CreditIndicator extends StatelessWidget {
  const CreditIndicator({super.key, required this.remaining});
  final int remaining;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return Opacity(
      opacity: 0.85,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('⛁', style: TextStyle(fontSize: GhostFont.caption, color: p.muted)),
          const SizedBox(width: GhostSpace.xs),
          Text(
            '$remaining ${remaining == 1 ? 'credit' : 'credits'}',
            style: TextStyle(
              fontSize: GhostFont.caption,
              fontWeight: FontWeight.w700,
              color: p.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class RouteActionBar extends StatelessWidget {
  const RouteActionBar({
    super.key,
    required this.name,
    required this.emoji,
    required this.onRegenerate,
    required this.onSave,
    required this.onExport,
    required this.onRefit,
    this.trailing,
    this.busy = false,
  });

  final String name;
  final String emoji;
  final VoidCallback onRegenerate;
  final VoidCallback onSave;
  final VoidCallback onExport;
  final VoidCallback onRefit;
  final Widget? trailing;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(width: GhostSpace.sm),
            Expanded(
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: p.text,
                ),
              ),
            ),
            if (trailing != null) trailing!,
            GhostButton(
              label: 'Re-fit',
              compact: true,
              variant: GhostButtonVariant.chromeless,
              onPressed: onRefit,
            ),
          ],
        ),
        const SizedBox(height: GhostSpace.md),
        Row(
          children: [
            Expanded(
              child: GhostButton(
                label: 'Regenerate',
                enabled: !busy,
                onPressed: onRegenerate,
              ),
            ),
            const SizedBox(width: GhostSpace.sm),
            Expanded(
              child: GhostButton(
                label: 'Save',
                enabled: !busy,
                onPressed: onSave,
              ),
            ),
            const SizedBox(width: GhostSpace.sm),
            Expanded(
              child: GhostButton(
                label: 'Export',
                enabled: !busy,
                variant: GhostButtonVariant.primary,
                onPressed: onExport,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class BuyCreditsPrompt extends StatelessWidget {
  const BuyCreditsPrompt({
    super.key,
    required this.onBuy,
    required this.onDismiss,
    this.busy = false,
  });

  final VoidCallback onBuy;
  final VoidCallback onDismiss;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final p = ghostPalette(context);
    return Container(
      padding: const EdgeInsets.all(GhostSpace.md),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(GhostRadius.md),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Out of export credits',
            style: TextStyle(
              fontSize: GhostFont.body,
              fontWeight: FontWeight.w800,
              color: p.text,
            ),
          ),
          const SizedBox(height: GhostSpace.xs),
          Text(
            'One GPX export costs one credit. Top up to keep tracing.',
            style: TextStyle(fontSize: GhostFont.caption, color: p.muted),
          ),
          const SizedBox(height: GhostSpace.sm),
          Row(
            children: [
              GhostButton(
                label: 'Buy 5 credits',
                compact: true,
                variant: GhostButtonVariant.primary,
                enabled: !busy,
                onPressed: onBuy,
              ),
              const SizedBox(width: GhostSpace.sm),
              GhostButton(
                label: 'Not now',
                compact: true,
                variant: GhostButtonVariant.chromeless,
                onPressed: onDismiss,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DrawPanel extends StatelessWidget {
  const DrawPanel({
    super.key,
    required this.canCommit,
    required this.committed,
    required this.onUndo,
    required this.onClear,
    required this.onCommit,
  });

  final bool canCommit;
  final bool committed;
  final VoidCallback onUndo;
  final VoidCallback onClear;
  final VoidCallback onCommit;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          GhostButton(
            label: 'Undo',
            compact: true,
            onPressed: onUndo,
          ),
          const SizedBox(width: GhostSpace.sm),
          GhostButton(
            label: 'Clear',
            compact: true,
            onPressed: onClear,
          ),
          const SizedBox(width: GhostSpace.sm),
          Expanded(
            child: GhostButton(
              label: committed ? 'Committed' : 'Commit',
              compact: true,
              variant: GhostButtonVariant.primary,
              enabled: canCommit && !committed,
              onPressed: onCommit,
            ),
          ),
        ],
      );
}
