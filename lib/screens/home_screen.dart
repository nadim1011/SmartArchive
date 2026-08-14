import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';
import '../models/document_model.dart';
import '../services/document_provider.dart';
import 'categories_screen.dart';
import 'scan_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  bool isGridView = true;
  bool isSearchActive = false;
  String searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
  }

  Future<void> _launchUrl(String? urlString) async {
    if (urlString == null) return;
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open document')),
        );
      }
    }
  }

  Future<void> _showUploadDialog(DocumentProvider provider) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles();
    if (result == null) return;

    final file = File(result.files.single.path!);
    final fileName = result.files.single.name;
    
    String docCategory = provider.selectedCategory == 'All' ? provider.categories[1] : provider.selectedCategory;
    final noteController = TextEditingController();
    final newCategoryController = TextEditingController();
    bool isAddingNewCategory = false;

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Upload Document'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.file, color: Theme.of(context).colorScheme.primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  value: isAddingNewCategory ? 'NEW' : docCategory,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  items: [
                    ...provider.categories.where((c) => c != 'All').map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }),
                    const DropdownMenuItem<String>(
                      value: 'NEW',
                      child: Text('+ Add New Category', style: TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
                    ),
                  ],
                  onChanged: (newValue) {
                    setDialogState(() {
                      if (newValue == 'NEW') {
                        isAddingNewCategory = true;
                      } else {
                        isAddingNewCategory = false;
                        docCategory = newValue!;
                      }
                    });
                  },
                ),
                if (isAddingNewCategory) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: newCategoryController,
                    decoration: InputDecoration(
                      labelText: 'Category Name',
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: noteController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Note (Optional)',
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                String finalCategory = isAddingNewCategory ? newCategoryController.text.trim() : docCategory;
                if (finalCategory.isEmpty) return;
                if (isAddingNewCategory) provider.addCategory(finalCategory);
                Navigator.pop(context);
                provider.uploadDocument(file, fileName, finalCategory, noteController.text);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Upload'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentProvider>();

    if (provider.errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage!),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        provider.clearError();
      });
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: _buildBody(provider),
      floatingActionButton: _currentIndex == 0 ? FloatingActionButton(
        onPressed: () => _showUploadDialog(provider),
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 4,
        child: const Icon(LucideIcons.plus, color: Colors.white),
      ) : null,
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey[400],
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
        items: const [
          BottomNavigationBarItem(icon: Icon(LucideIcons.house), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.layout_grid), label: 'Categories'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.scan), label: 'Scan'),
          BottomNavigationBarItem(icon: Icon(LucideIcons.user), label: 'Profile'),
        ],
      ),
    );
  }

  Widget _buildBody(DocumentProvider provider) {
    switch (_currentIndex) {
      case 0: return _buildHomeTab(provider);
      case 1: return CategoriesScreen(onCategorySelected: (cat) {
          provider.setSelectedCategory(cat);
          setState(() => _currentIndex = 0);
        });
      case 2: return const ScanScreen();
      case 3: return const ProfileScreen();
      default: return _buildHomeTab(provider);
    }
  }

  Widget _buildHomeTab(DocumentProvider provider) {
    final docs = provider.documents.where((doc) {
      bool matchesCategory = provider.selectedCategory == 'All' || doc.category == provider.selectedCategory;
      bool matchesSearch = searchQuery.isEmpty || 
          doc.name.toLowerCase().contains(searchQuery.toLowerCase()) || 
          doc.category.toLowerCase().contains(searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();

    return CustomScrollView(
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: HomeHeaderDelegate(
            provider: provider,
            isSearchActive: isSearchActive,
            searchController: _searchController,
            onSearchToggle: () {
              setState(() {
                isSearchActive = !isSearchActive;
                if (!isSearchActive) {
                  searchQuery = '';
                  _searchController.clear();
                }
              });
            },
            onSearchChanged: (val) {
              setState(() => searchQuery = val);
            },
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCategoryBar(provider),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      provider.selectedCategory == 'All' ? 'My Archive' : provider.selectedCategory,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                    ),
                    IconButton(
                      icon: Icon(isGridView ? LucideIcons.list : LucideIcons.layout_grid, size: 20, color: Colors.blueGrey[600]),
                      onPressed: () => setState(() => isGridView = !isGridView),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (docs.isEmpty && !provider.isLoading)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildEmptyState(provider),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            sliver: isGridView 
              ? SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.85,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildGridCard(docs[index], provider),
                    childCount: docs.length,
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _buildListCard(docs[index], provider),
                    ),
                    childCount: docs.length,
                  ),
                ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildCategoryBar(DocumentProvider provider) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: provider.categories.length,
        itemBuilder: (context, index) {
          final cat = provider.categories[index];
          final isSelected = provider.selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (_) => provider.setSelectedCategory(cat),
              backgroundColor: Colors.white,
              selectedColor: Theme.of(context).colorScheme.primary,
              showCheckmark: false,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.blueGrey[600],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
              elevation: isSelected ? 2 : 0,
              pressElevation: 0,
            ),
          );
        },
      ),
    );
  }

  Widget _buildGridCard(DocumentModel doc, DocumentProvider provider) {
    return GestureDetector(
      onTap: () => _launchUrl(doc.driveUrl),
      onLongPress: () => _showDocumentOptions(doc, provider),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: doc.iconColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: doc.thumbnailLink != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              doc.thumbnailLink!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Center(child: Icon(doc.icon, size: 48, color: doc.iconColor)),
                            ),
                          )
                        : Center(child: Icon(doc.icon, size: 48, color: doc.iconColor)),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Icon(doc.isPublic ? LucideIcons.lock_open : LucideIcons.lock, size: 14, color: Colors.blueGrey[400]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(doc.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Color(0xFF334155))),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(LucideIcons.calendar, size: 10, color: Colors.blueGrey[400]),
                const SizedBox(width: 4),
                Text(DateFormat('MMM dd, yyyy').format(doc.date), style: TextStyle(fontSize: 11, color: Colors.blueGrey[400], fontWeight: FontWeight.w500)),
                if (!provider.offlineFiles.contains(doc.name)) ...[
                  const Spacer(),
                  Icon(LucideIcons.download, size: 12, color: Colors.blueGrey[300]),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListCard(DocumentModel doc, DocumentProvider provider) {
    return GestureDetector(
      onTap: () => _launchUrl(doc.driveUrl),
      onLongPress: () => _showDocumentOptions(doc, provider),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(color: doc.iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: doc.thumbnailLink != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        doc.thumbnailLink!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Icon(doc.icon, color: doc.iconColor, size: 24),
                      ),
                    )
                  : Icon(doc.icon, color: doc.iconColor, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(doc.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF1E293B))),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(doc.category, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      Text('•', style: TextStyle(color: Colors.blueGrey[300])),
                      const SizedBox(width: 8),
                      Text(DateFormat('MMM dd, yyyy').format(doc.date), style: TextStyle(fontSize: 12, color: Colors.blueGrey[400])),
                      if (!provider.offlineFiles.contains(doc.name)) ...[
                        const SizedBox(width: 8),
                        Icon(LucideIcons.download, size: 14, color: Colors.blueGrey[300]),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Icon(doc.isPublic ? LucideIcons.lock_open : LucideIcons.lock, size: 16, color: Colors.blueGrey[300]),
          ],
        ),
      ),
    );
  }

  void _showDocumentOptions(DocumentModel doc, DocumentProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.blueGrey[200], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 25),
              Row(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(color: doc.iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                    child: Icon(doc.icon, color: doc.iconColor),
                  ),
                  const SizedBox(width: 15),
                  Expanded(child: Text(doc.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ),
              const SizedBox(height: 25),
              _buildActionTile(LucideIcons.pencil, 'Rename', Colors.blue, () => _showRenameDialog(doc, provider)),
              _buildActionTile(LucideIcons.link, 'Copy Link', Colors.blueGrey, () {
                 if (doc.driveUrl != null) {
                  Clipboard.setData(ClipboardData(text: doc.driveUrl!));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Link copied'), behavior: SnackBarBehavior.floating));
                }
              }),
              _buildActionTile(
                provider.offlineFiles.contains(doc.name) ? LucideIcons.circle_check : LucideIcons.download,
                provider.offlineFiles.contains(doc.name) ? 'Saved' : 'Save for Offline',
                provider.offlineFiles.contains(doc.name) ? Colors.green : Colors.orange,
                provider.offlineFiles.contains(doc.name) ? () {} : () async {
                  final path = await provider.saveForOffline(doc);
                  if (path != null && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Saved to: SmartArchive_Offline/${doc.name}'),
                        behavior: SnackBarBehavior.floating,
                        action: SnackBarAction(label: 'OK', onPressed: () {}),
                      ),
                    );
                  }
                },
              ),
              _buildActionTile(LucideIcons.share_2, 'Access Control', const Color(0xFF10B981), () => _showAccessDialog(doc, provider)),
              _buildActionTile(LucideIcons.trash_2, 'Delete Document', Colors.red, () => _showDeleteConfirmDialog(doc, provider)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionTile(IconData icon, String title, Color color, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: color, size: 20),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      onTap: () { Navigator.pop(context); onTap(); },
      contentPadding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
    );
  }

  void _showRenameDialog(DocumentModel doc, DocumentProvider provider) {
    final controller = TextEditingController(text: doc.name);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename'),
        content: SingleChildScrollView(
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () { provider.renameDocument(doc.id, controller.text); Navigator.pop(context); }, child: const Text('Save')),
        ],
      ),
    );
  }

  void _showAccessDialog(DocumentModel doc, DocumentProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Access Settings'),
        content: Text(doc.isPublic ? 'Make this document private?' : 'Make this document public?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () { provider.updateDocumentAccess(doc.id, !doc.isPublic); Navigator.pop(context); }, child: Text(doc.isPublic ? 'Make Private' : 'Make Public')),
        ],
      ),
    );
  }

  void _showDeleteConfirmDialog(DocumentModel doc, DocumentProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Document'),
        content: const Text('Are you sure? This will permanently remove the file from Google Drive.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () { provider.deleteDocument(doc.id); Navigator.pop(context); }, style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: const Text('Delete')),
        ],
      ),
    );
  }

  Widget _buildEmptyState(DocumentProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.folder_open, size: 80, color: Colors.blueGrey[200]),
          const SizedBox(height: 20),
          Text('No documents found', style: TextStyle(fontSize: 18, color: Colors.blueGrey[400], fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Text('Your archive is empty', style: TextStyle(fontSize: 14, color: Colors.blueGrey[300])),
          const SizedBox(height: 30),
          if (provider.documents.isEmpty)
            ElevatedButton.icon(
              onPressed: () => provider.loginAndFetch(),
              icon: const Icon(LucideIcons.cloud),
              label: const Text('Sync with Drive'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
        ],
      ),
    );
  }
}

class HomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  final DocumentProvider provider;
  final bool isSearchActive;
  final TextEditingController searchController;
  final VoidCallback onSearchToggle;
  final Function(String) onSearchChanged;

  HomeHeaderDelegate({
    required this.provider,
    required this.isSearchActive,
    required this.searchController,
    required this.onSearchToggle,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final progress = shrinkOffset / maxExtent;
    final user = provider.currentUser;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30 * (1 - progress))),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -20, right: -20,
            child: CircleAvatar(radius: 80, backgroundColor: Colors.white.withOpacity(0.05)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  if (isSearchActive)
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 50,
                            padding: const EdgeInsets.symmetric(horizontal: 15),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: TextField(
                              controller: searchController,
                              autofocus: true,
                              onChanged: onSearchChanged,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                hintText: 'Search documents...',
                                hintStyle: TextStyle(color: Colors.white70),
                                border: InputBorder.none,
                                icon: Icon(LucideIcons.search, color: Colors.white70, size: 20),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(LucideIcons.x, color: Colors.white),
                          onPressed: onSearchToggle,
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.white24,
                          backgroundImage: user?.photoUrl != null ? NetworkImage(user!.photoUrl!) : null,
                          child: user?.photoUrl == null ? const Icon(LucideIcons.user, color: Colors.white) : null,
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Hello, ${user?.displayName?.split(' ').last ?? 'Guest'}',
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                              Text(
                                'Manage your documents',
                                style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(LucideIcons.search, color: Colors.white),
                          onPressed: onSearchToggle,
                        ),
                      ],
                    ),
                  if (progress < 0.1 && !isSearchActive) ...[
                    const SizedBox(height: 10),
                    _buildStorageInfo(context),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageInfo(BuildContext context) {
    final percent = provider.totalStorage > 0 ? (provider.usedStorage / provider.totalStorage) : 0.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Cloud Storage', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
              Text(
                '${provider.usedStorage.toStringAsFixed(1)} GB / ${provider.totalStorage.toInt()} GB',
                style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 6,
              backgroundColor: Colors.white.withOpacity(0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  double get maxExtent => 240;
  @override
  double get minExtent => 110;
  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) => true;
}
