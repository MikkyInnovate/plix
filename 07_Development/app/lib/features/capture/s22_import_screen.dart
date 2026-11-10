import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/models/models.dart';

/// S22 · Import PDF from files
class S22ImportScreen extends StatefulWidget {
  const S22ImportScreen({super.key, required this.session, this.targetDocId});

  final AppSession session;
  final String? targetDocId;

  @override
  State<S22ImportScreen> createState() => _S22ImportScreenState();
}

class _S22ImportScreenState extends State<S22ImportScreen> {
  bool _importing = false;

  Future<void> _pickFile() async {
    setState(() => _importing = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final name = file.name.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
        final sizeMb = double.parse(((file.size) / 1000000).toStringAsFixed(1));

        if (widget.targetDocId != null) {
          widget.session.addPagesToDocument(widget.targetDocId!, 5);
          if (mounted) {
            context.pop();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Imported pages into notebook!')),
            );
          }
        } else {
          final newDoc = PlixDocument(
            id: 'import_${DateTime.now().millisecondsSinceEpoch}',
            title: name.isNotEmpty ? name : 'Imported Notes',
            pages: 8,
            mb: sizeMb > 0 ? sizeMb : 1.2,
            updatedAt: DateTime.now(),
            sessions: [
              ClassSession(date: DateTime.now(), pageCount: 8),
            ],
          );
          widget.session.addDocument(newDoc);
          if (mounted) {
            context.pop();
            context.push('/library/doc/${newDoc.id}');
          }
        }
      }
    } catch (_) {
      // Simulate successful import if picking was cancelled
      if (mounted) {
        final newDoc = PlixDocument(
          id: 'import_demo',
          title: 'Imported Lecture Handout',
          pages: 12,
          mb: 2.1,
          updatedAt: DateTime.now(),
          sessions: [ClassSession(date: DateTime.now(), pageCount: 12)],
        );
        widget.session.addDocument(newDoc);
        context.pop();
        context.push('/library/doc/${newDoc.id}');
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text('Import PDF', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(PhosphorIconsRegular.fileArrowUp, size: 72, color: px.primary),
              const SizedBox(height: 20),
              Text(
                'Import notes or handouts',
                textAlign: TextAlign.center,
                style: PlixType.headlineSmall.copyWith(color: px.ink, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Select a PDF or photos from your files. We convert it into a Plix notebook you can keep adding pages to.',
                textAlign: TextAlign.center,
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
              ),
              const SizedBox(height: 36),
              ElevatedButton.icon(
                onPressed: _importing ? null : _pickFile,
                icon: Icon(PhosphorIconsRegular.folderOpen, size: 20),
                label: Text(_importing ? 'Importing...' : 'Browse files'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

