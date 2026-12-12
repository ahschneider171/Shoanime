import 'package:flutter/material.dart';
import '../models/anime_models.dart';

class AnimeCard extends StatelessWidget {
  final AnimeSummary anime;
  final VoidCallback onTap;
  final double width;

  const AnimeCard({
    super.key,
    required this.anime,
    required this.onTap,
    this.width = 140,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (anime.poster.isNotEmpty)
                      Image.network(
                        anime.poster,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _posterFallback(),
                      )
                    else
                      _posterFallback(),
                    Positioned(
                      left: 6,
                      bottom: 6,
                      right: 6,
                      child: Row(
                        children: [
                          if (anime.episodes.sub > 0)
                            _badge(
                              'SUB ${anime.episodes.sub}',
                              const Color(0xFFE11D48),
                            ),
                          if (anime.episodes.dub > 0) ...[
                            const SizedBox(width: 4),
                            _badge(
                              'DUB ${anime.episodes.dub}',
                              const Color(0xFF7C3AED),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (anime.rank != null)
                      Positioned(
                        top: 6,
                        left: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.75),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '#${anime.rank}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              anime.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            if (anime.type != null && anime.type!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  anime.type!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white60,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _posterFallback() {
    return Container(
      color: const Color(0xFF1E1E2C),
      child: const Center(
        child: Icon(Icons.movie_outlined, color: Colors.white38, size: 32),
      ),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.9),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}
