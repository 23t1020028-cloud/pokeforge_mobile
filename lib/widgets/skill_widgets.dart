import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/database_models.dart';
import '../models/pokemon_model.dart';
import '../services/type_calculator.dart';
import 'pokemon_sprite.dart';
import 'type_badge.dart';

/// Huy hiệu phân loại kỹ năng: Physical / Special / Status.
class MoveCategoryBadge extends StatelessWidget {
  final String category;
  final bool compact;

  const MoveCategoryBadge({
    super.key,
    required this.category,
    this.compact = false,
  });

  static Color colorFor(String category) {
    switch (category.toLowerCase()) {
      case 'physical':
        return const Color(0xFFEF4444);
      case 'special':
        return const Color(0xFF3B82F6);
      default:
        return const Color(0xFF8B5CF6);
    }
  }

  static IconData iconFor(String category) {
    switch (category.toLowerCase()) {
      case 'physical':
        return Icons.flash_on_rounded;
      case 'special':
        return Icons.auto_awesome_rounded;
      default:
        return Icons.shield_outlined;
    }
  }

  static String labelFor(String category) {
    switch (category.toLowerCase()) {
      case 'physical':
        return 'Physical';
      case 'special':
        return 'Special';
      default:
        return 'Status';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(category);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3.5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconFor(category), size: compact ? 11 : 13, color: color),
          const SizedBox(width: 3),
          Text(
            labelFor(category),
            style: TextStyle(
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Huy hiệu STAB (×1.5 hoặc ×2.0 khi trùng cả hệ gốc lẫn Tera Type).
class StabBadge extends StatelessWidget {
  final bool isDoubleStab;
  final bool compact;

  const StabBadge({
    super.key,
    this.isDoubleStab = false,
    this.compact = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDoubleStab
        ? AppTheme.amber(context)
        : AppTheme.emerald(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        isDoubleStab ? 'STAB ×2' : 'STAB ×1.5',
        style: TextStyle(
          fontSize: compact ? 9.5 : 10.5,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }
}

/// Nhãn phương thức học chiêu (Lv.15, TM, Tutor, Egg).
class LearnMethodBadge extends StatelessWidget {
  final PokemonMoveEntry entry;

  const LearnMethodBadge({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final label = entry.methodBadge;
    if (label.isEmpty) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    final isLevel = entry.learnMethod == 'level-up';
    final color = isLevel ? cs.primary : const Color(0xFF64748B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: isLevel ? cs.primary : cs.onSurface.withValues(alpha: 0.75),
        ),
      ),
    );
  }
}

/// Thẻ hiển thị 1 kỹ năng chiến đấu (Move) đầy đủ thông tin competitive.
class SkillMoveCard extends StatelessWidget {
  final String slug;
  final MoveModel? move;
  final PokemonMoveEntry? learnEntry;
  final List<String> pokemonTypes;
  final String? teraType;
  final bool selected;
  final bool disabled;
  final VoidCallback? onTap;
  final VoidCallback? onInfoTap;

  const SkillMoveCard({
    super.key,
    required this.slug,
    this.move,
    this.learnEntry,
    this.pokemonTypes = const [],
    this.teraType,
    this.selected = false,
    this.disabled = false,
    this.onTap,
    this.onInfoTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mv = move;
    final typeColor =
        mv != null ? AppConstants.typeColor(mv.type) : cs.outline;
    final isStab = mv != null &&
        (pokemonTypes.isNotEmpty || teraType != null) &&
        mv.isStabFor(pokemonTypes, teraType: teraType);
    final isDoubleStab = mv != null &&
        teraType != null &&
        teraType!.toLowerCase() == mv.type.toLowerCase() &&
        pokemonTypes.any((t) => t.toLowerCase() == mv.type.toLowerCase());
    final effPower = mv?.effectivePowerFor(pokemonTypes, teraType: teraType);

    return Opacity(
      opacity: disabled ? 0.48 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: selected
              ? typeColor.withValues(alpha: 0.14)
              : Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? typeColor.withValues(alpha: 0.75)
                : Theme.of(context).dividerColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: disabled ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 18,
                      decoration: BoxDecoration(
                        color: typeColor,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            mv?.displayName ?? AppConstants.titleCase(slug),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (learnEntry != null)
                            LearnMethodBadge(entry: learnEntry!),
                          if (isStab)
                            StabBadge(isDoubleStab: isDoubleStab),
                        ],
                      ),
                    ),
                    if (mv != null) TypeBadge(type: mv.type, compact: true),
                    if (onInfoTap != null) ...[
                      const SizedBox(width: 4),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: onInfoTap,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (mv != null) ...[
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      MoveCategoryBadge(category: mv.category, compact: true),
                      _StatMicroChip(
                        label: 'Pow',
                        value: mv.power != null
                            ? (isStab && effPower != mv.power
                                ? '${mv.power}→$effPower'
                                : '${mv.power}')
                            : '—',
                        highlight: isStab && mv.power != null,
                      ),
                      _StatMicroChip(
                        label: 'Acc',
                        value: mv.accuracy != null ? '${mv.accuracy}%' : '—',
                      ),
                      _StatMicroChip(label: 'PP', value: '${mv.pp}'),
                      if (mv.priority != 0)
                        _StatMicroChip(
                          label: 'Pri',
                          value: mv.priority > 0
                              ? '+${mv.priority}'
                              : '${mv.priority}',
                          highlight: mv.priority > 0,
                        ),
                      if (mv.target.isNotEmpty)
                        _StatMicroChip(label: 'Target', value: mv.target),
                    ],
                  ),
                  if (mv.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      mv.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: cs.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ] else ...[
                  const SizedBox(height: 4),
                  Text(
                    'Chạm để xem thông tin kỹ năng',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatMicroChip extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _StatMicroChip({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final accent = AppTheme.emerald(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: highlight
            ? accent.withValues(alpha: 0.14)
            : cs.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(6),
      ),
      child: RichText(
        text: TextSpan(
          style: DefaultTextStyle.of(context).style.copyWith(fontSize: 10.5),
          children: [
            TextSpan(
              text: '$label ',
              style: TextStyle(
                color: cs.onSurface.withValues(alpha: 0.55),
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(
              text: value,
              style: TextStyle(
                color: highlight ? accent : cs.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thẻ hiển thị 1 Đặc tính nội tại (Ability) của Pokémon.
class SkillAbilityCard extends StatelessWidget {
  final PokemonAbilitySlot slot;
  final AbilityModel? info;
  final bool isSelected;
  final VoidCallback? onTap;

  const SkillAbilityCard({
    super.key,
    required this.slot,
    this.info,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final badgeColor =
        slot.isHidden ? AppTheme.amber(context) : cs.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected
            ? badgeColor.withValues(alpha: 0.12)
            : cs.onSurface.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? badgeColor.withValues(alpha: 0.65)
              : Theme.of(context).dividerColor,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  slot.isHidden
                      ? Icons.stars_rounded
                      : Icons.auto_awesome_rounded,
                  size: 18,
                  color: badgeColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          slot.displayName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            slot.isHidden ? 'Hidden Ability' : 'Normal',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: badgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (info != null && info!.description.isNotEmpty)
                          ? info!.description
                          : 'Chạm để xem thông tin chi tiết đặc tính này.',
                      style: TextStyle(
                        fontSize: 12.2,
                        height: 1.38,
                        color: cs.onSurface.withValues(alpha: 0.74),
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null)
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 2),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: cs.onSurface.withValues(alpha: 0.45),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet xem chi tiết 1 Chiêu thức (Move) kèm phân tích STAB & tương khắc hệ tấn công.
Future<void> showMoveDetailSheet(
  BuildContext context, {
  required String slug,
  MoveModel? move,
  PokemonMoveEntry? learnEntry,
  List<String> pokemonTypes = const [],
  String? teraType,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final mv = move ??
      MoveModel(
        name: slug,
        type: 'normal',
        category: 'status',
        description: 'Chưa có dữ liệu mô tả chi tiết trên máy chủ.',
      );
  final tint = AppConstants.typeColor(mv.type);
  final isStab = (pokemonTypes.isNotEmpty || teraType != null) &&
      mv.isStabFor(pokemonTypes, teraType: teraType);
  final isDoubleStab = teraType != null &&
      teraType.toLowerCase() == mv.type.toLowerCase() &&
      pokemonTypes.any((t) => t.toLowerCase() == mv.type.toLowerCase());
  final effPower = mv.effectivePowerFor(pokemonTypes, teraType: teraType);
  final atkSummary = TypeCalculator.attackSummary(mv.type);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      tint.withValues(alpha: 0.28),
                      tint.withValues(alpha: 0.06),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: tint.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TypeBadge(type: mv.type),
                        MoveCategoryBadge(category: mv.category),
                        if (isStab)
                          StabBadge(
                            isDoubleStab: isDoubleStab,
                            compact: false,
                          ),
                        if (learnEntry != null)
                          LearnMethodBadge(entry: learnEntry),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      mv.displayName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (mv.target.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Mục tiêu: ${mv.target}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4 ô thông số
              Row(
                children: [
                  Expanded(
                    child: _DetailMetricBox(
                      label: 'Power',
                      value: mv.power != null ? '${mv.power}' : '—',
                      subValue: (isStab && mv.power != null && effPower != mv.power)
                          ? 'STAB → $effPower'
                          : null,
                      accentColor: isStab ? AppTheme.emerald(ctx) : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DetailMetricBox(
                      label: 'Accuracy',
                      value: mv.accuracy != null ? '${mv.accuracy}%' : '—',
                      subValue: mv.accuracy == null ? 'Luôn trúng / Tự thân' : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DetailMetricBox(
                      label: 'PP',
                      value: '${mv.pp}',
                      subValue: 'Max ${(mv.pp * 8) ~/ 5}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DetailMetricBox(
                      label: 'Priority',
                      value: mv.priority > 0
                          ? '+${mv.priority}'
                          : '${mv.priority}',
                      accentColor: mv.priority > 0
                          ? AppTheme.emerald(ctx)
                          : (mv.priority < 0 ? AppTheme.danger(ctx) : null),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Mô tả hiệu ứng
              const Text(
                'Hiệu ứng kỹ năng',
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(ctx).dividerColor),
                ),
                child: Text(
                  mv.description.isNotEmpty
                      ? mv.description
                      : 'Chưa có mô tả chi tiết cho kỹ năng này.',
                  style: const TextStyle(fontSize: 13, height: 1.45),
                ),
              ),

              // Tương khắc tấn công khi là chiêu gây sát thương
              if (AppConstants.damagingCategories
                  .contains(mv.category.toLowerCase())) ...[
                const SizedBox(height: 14),
                Text(
                  'Hiệu quả hệ ${AppConstants.titleCase(mv.type)} khi tấn công',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (atkSummary.superEffective.isNotEmpty)
                  _SheetTypeRow(
                    label: 'Siêu hiệu quả ×2',
                    types: atkSummary.superEffective,
                    color: AppTheme.emerald(ctx),
                  ),
                if (atkSummary.notVeryEffective.isNotEmpty)
                  _SheetTypeRow(
                    label: 'Kém hiệu quả ×0.5',
                    types: atkSummary.notVeryEffective,
                    color: AppTheme.amber(ctx),
                  ),
                if (atkSummary.noEffect.isNotEmpty)
                  _SheetTypeRow(
                    label: 'Vô hiệu ×0',
                    types: atkSummary.noEffect,
                    color: AppTheme.danger(ctx),
                  ),
              ],

              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onAction();
                    },
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: Text(actionLabel),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Bottom sheet xem chi tiết 1 Đặc tính (Ability) và danh sách Pokémon cùng sở hữu.
Future<void> showAbilityDetailSheet(
  BuildContext context, {
  required String abilitySlug,
  bool isHidden = false,
  AbilityModel? info,
  List<PokemonModel> owners = const [],
  ValueChanged<PokemonModel>? onTapPokemon,
}) {
  final displayName = info?.displayName ?? AppConstants.titleCase(abilitySlug);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      final badgeColor = isHidden ? AppTheme.amber(ctx) : cs.primary;

      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: owners.isEmpty ? 0.42 : 0.68,
        minChildSize: 0.35,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    badgeColor.withValues(alpha: 0.24),
                    badgeColor.withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: badgeColor.withValues(alpha: 0.38)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isHidden
                            ? Icons.stars_rounded
                            : Icons.auto_awesome_rounded,
                        color: badgeColor,
                        size: 20,
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isHidden ? 'Hidden Ability' : 'Đặc tính nội tại',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Mô tả hiệu ứng',
              style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.onSurface.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(ctx).dividerColor),
              ),
              child: Text(
                (info != null && info.description.isNotEmpty)
                    ? info.description
                    : 'Chưa có mô tả chi tiết cho đặc tính này.',
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
            ),
            if (owners.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Pokémon sở hữu đặc tính này (${owners.length})',
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              ...owners.map((p) {
                final slot = p.abilities.firstWhere(
                  (a) =>
                      AppConstants.slugify(a.name) ==
                      AppConstants.slugify(abilitySlug),
                  orElse: () => PokemonAbilitySlot(name: abilitySlug),
                );
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    onTap: onTapPokemon == null
                        ? null
                        : () {
                            Navigator.of(ctx).pop();
                            onTapPokemon(p);
                          },
                    leading: PokemonSprite(url: p.effectiveSprite, size: 44),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (slot.isHidden)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.amber(ctx)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              'Hidden',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.amber(ctx),
                              ),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Wrap(
                        spacing: 4,
                        children: p.types
                            .map((t) => TypeBadge(type: t, compact: true))
                            .toList(),
                      ),
                    ),
                    trailing: Text(
                      'BST ${p.baseStatTotal}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      );
    },
  );
}

class _DetailMetricBox extends StatelessWidget {
  final String label;
  final String value;
  final String? subValue;
  final Color? accentColor;

  const _DetailMetricBox({
    required this.label,
    required this.value,
    this.subValue,
    this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: cs.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: accentColor,
            ),
          ),
          if (subValue != null) ...[
            const SizedBox(height: 2),
            Text(
              subValue!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: accentColor ?? cs.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SheetTypeRow extends StatelessWidget {
  final String label;
  final List<String> types;
  final Color color;

  const _SheetTypeRow({
    required this.label,
    required this.types,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children:
                  types.map((t) => TypeBadge(type: t, compact: true)).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
