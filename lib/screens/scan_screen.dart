import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:provider/provider.dart';
import '../services/document_provider.dart';
import 'image_edit_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  File? _selectedImage;
  final ImagePicker _picker = ImagePicker();
  bool _isPdfMode = true;
  bool _isUploading = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  String _selectedCategory = '';

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source, imageQuality: 90);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _nameController.text = "Scan_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}";
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<File> _generatePdf(File imageFile) async {
    final pdf = pw.Document();
    final image = pw.MemoryImage(imageFile.readAsBytesSync());
    pdf.addPage(pw.Page(build: (pw.Context context) => pw.Center(child: pw.Image(image))));
    final output = await getTemporaryDirectory();
    final file = File("${output.path}/${_nameController.text}.pdf");
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  Future<void> _uploadScan() async {
    if (_selectedImage == null) return;
    final provider = context.read<DocumentProvider>();
    if (_selectedCategory.isEmpty) _selectedCategory = provider.categories.length > 1 ? provider.categories[1] : 'Others';

    setState(() => _isUploading = true);
    try {
      File fileToUpload = _selectedImage!;
      String finalName = _nameController.text;
      if (_isPdfMode) {
        fileToUpload = await _generatePdf(_selectedImage!);
        if (!finalName.toLowerCase().endsWith('.pdf')) finalName += ".pdf";
      } else {
        String ext = path.extension(_selectedImage!.path);
        if (!finalName.toLowerCase().endsWith(ext.toLowerCase())) finalName += ext;
      }
      await provider.uploadDocument(fileToUpload, finalName, _selectedCategory, _noteController.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Successfully uploaded to Drive'), behavior: SnackBarBehavior.floating));
        setState(() { _selectedImage = null; _nameController.clear(); _noteController.clear(); _isUploading = false; });
      }
    } catch (e) {
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e'))); setState(() => _isUploading = false); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentProvider>();
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(title: const Text('New Scan', style: TextStyle(fontWeight: FontWeight.w800)), centerTitle: true, backgroundColor: Colors.transparent),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _buildImagePreview(),
            const SizedBox(height: 30),
            if (_selectedImage == null) _buildPickOptions() else _buildUploadForm(provider),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    return Container(
      height: 350,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: _selectedImage != null
          ? Stack(
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(28), child: Image.file(_selectedImage!, fit: BoxFit.contain, width: double.infinity, height: double.infinity)),
                Positioned(
                  bottom: 15, right: 15,
                  child: FloatingActionButton(
                    heroTag: 'edit',
                    onPressed: () async {
                      final edited = await Navigator.push<File>(context, MaterialPageRoute(builder: (_) => ImageEditScreen(imageFile: _selectedImage!)));
                      if (edited != null) setState(() => _selectedImage = edited);
                    },
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: const Icon(LucideIcons.pencil, color: Colors.white),
                  ),
                ),
              ],
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.scan_line, size: 80, color: Colors.blueGrey[200]),
                const SizedBox(height: 15),
                Text('Scan your document', style: TextStyle(color: Colors.blueGrey[400], fontWeight: FontWeight.w600)),
              ],
            ),
    );
  }

  Widget _buildPickOptions() {
    return Row(
      children: [
        Expanded(child: _buildBigBtn(onPressed: () => _pickImage(ImageSource.camera), icon: LucideIcons.camera, label: 'Camera', color: Theme.of(context).colorScheme.primary)),
        const SizedBox(width: 16),
        Expanded(child: _buildBigBtn(onPressed: () => _pickImage(ImageSource.gallery), icon: LucideIcons.images, label: 'Gallery', color: Colors.blueGrey[800]!)),
      ],
    );
  }

  Widget _buildBigBtn({required VoidCallback onPressed, required IconData icon, required String label, required Color color}) {
    return ElevatedButton.icon(
      onPressed: onPressed, icon: Icon(icon, size: 20), label: Text(label),
      style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
    );
  }

  Widget _buildUploadForm(DocumentProvider provider) {
    if (_selectedCategory.isEmpty && provider.categories.length > 1) _selectedCategory = provider.categories[1];
    return Column(
      children: [
        TextField(
          controller: _nameController,
          decoration: InputDecoration(labelText: 'Document Name', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _selectedCategory.isEmpty ? null : _selectedCategory,
          decoration: InputDecoration(labelText: 'Category', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
          items: provider.categories.where((c) => c != 'All').map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (val) => setState(() => _selectedCategory = val!),
        ),
        const SizedBox(height: 16),
        TextField(controller: _noteController, maxLines: 2, decoration: InputDecoration(labelText: 'Notes', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none))),
        const SizedBox(height: 10),
        SwitchListTile(
          title: const Text('Convert to PDF', style: TextStyle(fontWeight: FontWeight.bold)),
          value: _isPdfMode, activeColor: Theme.of(context).colorScheme.primary,
          onChanged: (val) => setState(() => _isPdfMode = val),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: OutlinedButton(onPressed: () => setState(() => _selectedImage = null), style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: const Text('Discard'))),
            const SizedBox(width: 16),
            Expanded(child: ElevatedButton(onPressed: _isUploading ? null : _uploadScan, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))), child: _isUploading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Save to Vault'))),
          ],
        ),
      ],
    );
  }
}
