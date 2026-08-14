import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:path/path.dart' as p;

class DocumentModel {
  final String id;
  final String name;
  final String category;
  final DateTime date;
  final String? driveUrl;
  final String? thumbnailLink;
  final String? note;
  final bool isPublic;

  DocumentModel({
    required this.id,
    required this.name,
    required this.category,
    required this.date,
    this.driveUrl,
    this.thumbnailLink,
    this.note,
    this.isPublic = false,
  });

  String get extension => p.extension(name).toLowerCase();

  IconData get icon {
    switch (extension) {
      case '.pdf':
        return LucideIcons.file_text;
      case '.jpg':
      case '.jpeg':
      case '.png':
      case '.webp':
      case '.gif':
        return LucideIcons.images;
      case '.doc':
      case '.docx':
        return LucideIcons.file_code; // Using as word
      case '.xls':
      case '.xlsx':
        return LucideIcons.file_spreadsheet;
      case '.ppt':
      case '.pptx':
        return LucideIcons.presentation;
      case '.txt':
        return LucideIcons.file_type;
      case '.zip':
      case '.rar':
      case '.7z':
        return LucideIcons.archive;
      case '.mp4':
      case '.mov':
      case '.avi':
        return LucideIcons.video;
      case '.mp3':
      case '.wav':
      case '.m4a':
        return LucideIcons.music;
      default:
        return LucideIcons.file;
    }
  }

  Color get iconColor {
    switch (extension) {
      case '.pdf':
        return Colors.redAccent;
      case '.jpg':
      case '.jpeg':
      case '.png':
      case '.webp':
        return Colors.green;
      case '.doc':
      case '.docx':
        return Colors.blue;
      case '.xls':
      case '.xlsx':
        return const Color(0xFF10B981); // Emerald
      case '.ppt':
      case '.pptx':
        return Colors.orange;
      case '.zip':
      case '.rar':
        return Colors.amber;
      default:
        return Colors.blueGrey;
    }
  }
}
