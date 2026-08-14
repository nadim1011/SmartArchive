import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import '../services/document_provider.dart';

class CategoriesScreen extends StatelessWidget {
  final Function(String) onCategorySelected;

  const CategoriesScreen({super.key, required this.onCategorySelected});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentProvider>();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Categories', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.0,
          ),
          itemCount: provider.categories.length,
          itemBuilder: (context, index) {
            final category = provider.categories[index];
            final count = provider.documents.where((d) => d.category == category).length;
            final isAll = category == 'All';
            final displayCount = isAll ? provider.documents.length : count;

            return _buildCategoryCard(context, category, displayCount);
          },
        ),
      ),
    );
  }

  Widget _buildCategoryCard(BuildContext context, String title, int count) {
    IconData icon;
    Color color;

    switch (title) {
      case 'All': icon = LucideIcons.layers; color = Colors.indigo; break;
      case 'Personal': icon = LucideIcons.user; color = Colors.blue; break;
      case 'ID': icon = LucideIcons.id_card; color = Colors.purple; break;
      case 'Certificates': icon = LucideIcons.award; color = Colors.orange; break;
      case 'Education': icon = LucideIcons.graduation_cap; color = const Color(0xFF10B981); break;
      default: icon = LucideIcons.folder; color = Colors.blueGrey;
    }

    return GestureDetector(
      onTap: () => onCategorySelected(title),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 24),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF334155))),
                const SizedBox(height: 4),
                Text('$count items', style: TextStyle(fontSize: 12, color: Colors.blueGrey[400], fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
