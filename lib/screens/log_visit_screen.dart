import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_state.dart';
import '../models/visit.dart';
import '../theme/app_theme.dart';

class LogVisitScreen extends StatefulWidget {
  const LogVisitScreen({super.key, required this.state});

  final AppState state;

  @override
  State<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends State<LogVisitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopController = TextEditingController();
  final _noteController = TextEditingController();
  VisitOutcome _outcome = VisitOutcome.open;
  bool _saving = false;
  final _picker = ImagePicker();
  XFile? _photo;

  @override
  void dispose() {
    _shopController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log visit'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              const Text(
                'Saved on this phone first. Sync runs in the background when signal returns.',
                style: TextStyle(color: AppTheme.slate, height: 1.4),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _shopController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Shop name',
                  hintText: 'e.g. Patel General Store',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter the shop name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'Outcome',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: VisitOutcome.values.map((outcome) {
                  final selected = outcome == _outcome;
                  return ChoiceChip(
                    label: Text(outcome.label),
                    selected: selected,
                    onSelected: (_) => setState(() => _outcome = outcome),
                    selectedColor: AppTheme.forestSoft,
                    labelStyle: TextStyle(
                      color: selected ? AppTheme.forest : AppTheme.ink,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: selected ? AppTheme.forest : AppTheme.line,
                    ),
                    backgroundColor: Colors.white,
                    showCheckmark: false,
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _noteController,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Note',
                  alignLabelWithHint: true,
                  hintText: 'Who you met, stock levels, next step…',
                ),
              ),
              if (widget.state.photosEnabled) ...[
                const SizedBox(height: 20),
                const Text(
                  'Shop front photo',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 10),
                if (_photo != null)
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_photo!.path),
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton.filledTonal(
                          tooltip: 'Remove photo',
                          onPressed: () => setState(() => _photo = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Take photo'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickPhoto(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Gallery'),
                        ),
                      ),
                    ],
                  ),
              ],
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Save visit'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final photo = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 75,
      );
      if (photo != null && mounted) setState(() => _photo = photo);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not get photo: $e')),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await widget.state.logVisit(
        shopName: _shopController.text,
        outcome: _outcome,
        note: _noteController.text,
        photoSourcePath: _photo?.path,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save visit: $e')),
      );
    }
  }
}
