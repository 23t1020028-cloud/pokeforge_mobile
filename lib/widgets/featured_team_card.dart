import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/pokemon_model.dart';
import '../models/team_model.dart';
import 'pokemon_sprite.dart';

/// Card đội hình nổi bật mô phỏng trải nghiệm `pokechamp.gg/teams/doubles/featured/`.
class FeaturedTeamCard extends StatelessWidget {
  final FeaturedTeamModel team;
  final PokemonModel? Function(int id) resolvePokemon;
  final String? Function(String slug)? resolveItemImage;
  final VoidCallback onTap;
  final VoidCallback onClone;

  const FeaturedTeamCard({
    super.key,
    required this.team,
    required this.resolvePokemon,
    this.resolveItemImage,
    required this.onTap,
    required this.onClone,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final amberColor = AppTheme.amber(context);
    final emeraldColor = AppTheme.emerald(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Event badge + Archetype + Win rate
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: amberColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: amberColor.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      team.eventTag,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: amberColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      team.archetype,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (team.winRate > 0) ...[
                    Icon(
                      Icons.trending_up,
                      size: 14,
                      color: emeraldColor,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '${team.winRate.toStringAsFixed(1)}% WR',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: emeraldColor,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Text(
                team.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'bởi ${team.author} · ${team.format}',
                style: TextStyle(
                  fontSize: 12,
                  color: cs.onSurface.withValues(alpha: 0.62),
                ),
              ),
              const SizedBox(height: 12),

              // 6 Pokémon sprite showcase grid
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.24)
                      : cs.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: team.members.map((m) {
                    final poke = resolvePokemon(m.pokemonId);
                    final sprite = poke?.effectiveSprite ??
                        AppConstants.pokemonSpriteUrl(m.pokemonId);
                    final typeTint = poke != null && poke.types.isNotEmpty
                        ? AppConstants.typeColor(poke.types.first)
                        : cs.primary;
                    return Expanded(
                      child: Column(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: typeTint.withValues(alpha: 0.14),
                                  border: Border.all(
                                    color: typeTint.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: PokemonSprite(url: sprite, size: 42),
                              ),
                              if (m.item != null && m.item!.isNotEmpty)
                                Positioned(
                                  right: -3,
                                  bottom: -3,
                                  child: Container(
                                    width: 19,
                                    height: 19,
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF0F172A)
                                          : Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: cs.outline.withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: Image.network(
                                        resolveItemImage?.call(m.item!) ??
                                            AppConstants.itemSpriteUrl(m.item!),
                                        width: 15,
                                        height: 15,
                                        errorBuilder: (c, e, s) => Icon(
                                          Icons.inventory_2,
                                          size: 10,
                                          color: cs.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            poke?.displayName ?? '#${m.pokemonId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (team.summary.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  team.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: cs.onSurface.withValues(alpha: 0.78),
                  ),
                ),
              ],
              const SizedBox(height: 12),

              // Rental code + Clone button
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: team.rentalCode));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Đã sao chép Rental Code: ${team.rentalCode}',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: cs.outline.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.qr_code_2, size: 16, color: cs.primary),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                team.rentalCode,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.copy_rounded,
                              size: 13,
                              color: cs.onSurface.withValues(alpha: 0.55),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: onClone,
                    icon: const Icon(Icons.copy_all_rounded, size: 16),
                    label: const Text(
                      'Clone',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
