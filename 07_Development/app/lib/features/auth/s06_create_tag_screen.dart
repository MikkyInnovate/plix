import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/services/supabase_service.dart';
import '../../core/session.dart';

/// S06 · Create your Tag
class S06CreateTagScreen extends StatefulWidget {
  const S06CreateTagScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S06CreateTagScreen> createState() => _S06CreateTagScreenState();
}

class _S06CreateTagScreenState extends State<S06CreateTagScreen> {
  final TextEditingController _handleController = TextEditingController();
  late String _selectedEmoji;
  late PlixTagColor _selectedColor;
  String? _error;

  final List<String> _emojis = const [
    '🦒', '📚', '🌻', '🐝', '🍊', '🧪', '🐢', '☕',
    '📐', '🎻', '🌙', '🎧', '🚲', '🌿', '🦉', '🐙',
  ];

  @override
  void initState() {
    super.initState();
    _selectedEmoji = widget.session.tagEmoji ?? '🦒';
    final colourName = widget.session.tagColour ?? 'apricot';
    _selectedColor = PlixTagColors.byId(colourName);

    final initialHandle = widget.session.tagHandle ?? '@ifeoma';
    _handleController.text = initialHandle.replaceFirst('@', '');

    _handleController.addListener(() {
      setState(() {
        final text = _handleController.text.trim();
        if (text.isEmpty) {
          _error = 'Handle is required';
        } else if (text.length < 3) {
          _error = 'Must be at least 3 characters';
        } else if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(text)) {
          _error = 'Only letters, numbers and _ allowed';
        } else {
          _error = null;
        }
      });
    });
  }

  @override
  void dispose() {
    _handleController.dispose();
    super.dispose();
  }

  void _onSave() async {
    final raw = _handleController.text.trim();
    if (raw.isEmpty || _error != null) return;

    final handle = '@$raw';
    widget.session.setTag(
      emoji: _selectedEmoji,
      colour: _selectedColor.id,
      handle: handle,
    );

    await SupabaseService.updateProfileTag(
      handle: handle,
      emoji: _selectedEmoji,
      color: _selectedColor.id,
    );

    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final handleText = '@${_handleController.text.trim()}';

    return Scaffold(
      backgroundColor: px.ground,
      appBar: AppBar(
        backgroundColor: px.ground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          widget.isEdit ? 'Edit your Tag' : 'Create your Tag',
          style: PlixType.titleLarge.copyWith(color: px.ink),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Your Tag is how classmates know you. It goes on your notes, publications and the leaderboard.',
                      style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                    ),
                    const SizedBox(height: 20),

                    // Live Tag Preview & Swatches
                    PlixTagMaker(
                      emojis: _emojis,
                      emoji: _selectedEmoji,
                      color: _selectedColor,
                      handle: handleText.isNotEmpty ? handleText : '@handle',
                      onEmojiChanged: (e) => setState(() => _selectedEmoji = e),
                      onColorChanged: (c) => setState(() => _selectedColor = c),
                    ),
                    const SizedBox(height: 28),

                    // Handle Input
                    Text('Handle', style: PlixType.titleSmall.copyWith(color: px.inkMuted)),
                    const SizedBox(height: 8),
                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: px.cardBg,
                        borderRadius: BorderRadius.circular(PlixRadius.card),
                        border: Border.all(
                          color: _error != null ? px.error : px.searchBorder,
                          width: 1,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          Text(
                            '@',
                            style: PlixType.titleMedium.copyWith(
                              color: px.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: TextField(
                              controller: _handleController,
                              style: PlixType.bodyMedium.copyWith(
                                color: px.ink,
                                fontWeight: FontWeight.w600,
                              ),
                              decoration: InputDecoration(
                                hintText: 'username',
                                hintStyle: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          _error!,
                          style: PlixType.labelSmall.copyWith(color: px.error),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 6, left: 4),
                        child: Text(
                          'Letters, digits and _ only (3–24 characters)',
                          style: PlixType.labelSmall.copyWith(color: px.inkMuted),
                        ),
                      ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),

            // Save Tag Button
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              decoration: BoxDecoration(
                color: px.ground,
                border: Border(top: BorderSide(color: px.hairline, width: 0.5)),
              ),
              child: ElevatedButton(
                onPressed: _error == null && _handleController.text.trim().isNotEmpty ? _onSave : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: px.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: px.surfaceContainerLow,
                  disabledForegroundColor: px.inkMuted,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(PlixRadius.full),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  widget.isEdit ? 'Save changes' : 'Save Tag',
                  style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

