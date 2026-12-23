import 'package:flutter/material.dart';
import '../models/book.dart';

class BookCover extends StatelessWidget {
  final Book book;
  final bool showPurchasedBadge;
  final double borderRadius;
  final bool? isFavorite;
  final VoidCallback? onToggleFavorite;

  const BookCover({
    super.key,
    required this.book,
    this.showPurchasedBadge = false,
    this.borderRadius = 16,
    this.isFavorite,
    this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(int.parse('FF${book.colorHex}', radix: 16));
    final assetPath = 'assets/covers/${book.id}.png';

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            assetPath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color, color.withOpacity(0.65)],
                ),
              ),
              child: const Center(
                child: Icon(Icons.menu_book, size: 52, color: Colors.white),
              ),
            ),
          ),
          if (showPurchasedBadge)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF00B894),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'خریداری شده',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Vazirmatn',
                  ),
                ),
              ),
            ),
          if (onToggleFavorite != null)
            Positioned(
              top: 8,
              left: 8,
              child: Material(
                color: Colors.black.withOpacity(0.4),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onToggleFavorite,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      (isFavorite ?? false)
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: (isFavorite ?? false)
                          ? Colors.redAccent
                          : Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
