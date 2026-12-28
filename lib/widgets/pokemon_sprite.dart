import 'package:flutter/material.dart';

class PokemonSprite extends StatelessWidget {
  final String url;
  final double size;

  const PokemonSprite({super.key, required this.url, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return SizedBox(
          width: size,
          height: size,
          child: Center(
            child: SizedBox(
              width: size * 0.35,
              height: size * 0.35,
              child: const CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stack) {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
          ),
          child: Icon(
            Icons.catching_pokemon,
            size: size * 0.55,
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
          ),
        );
      },
    );
  }
}
