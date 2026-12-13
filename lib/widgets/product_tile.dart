import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/product.dart';
import '../presentation/state/app_state.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.imageFile, this.size = 54});
  final String? imageFile;
  final double size;
  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: const Color(0xFFF0F5F2), borderRadius: BorderRadius.circular(14)),
      child: const Text('📦', style: TextStyle(fontSize: 22)),
    );
    if (imageFile == null) return box;
    final path = context.read<AppState>().images.pathOf(imageFile!);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.file(
        File(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 3).round(),
        errorBuilder: (_, __, ___) => box,
      ),
    );
  }
}

/// بطاقة مادة (.product في HTML)
class ProductTile extends StatelessWidget {
  const ProductTile({super.key, required this.product, required this.subtitle, required this.trailing, this.onTap});
  final Product product;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: C.line)),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(children: [
                ProductImage(imageFile: product.imageFile),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(product.name, style: ts(14, w: 900)),
                    Text(subtitle, style: ts(11, color: C.muted)),
                  ]),
                ),
                const SizedBox(width: 12),
                trailing,
              ]),
            ),
          ),
        ),
      );
}
