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
  late TextEditingController _handleController;
  late String _selectedEmoji;
  late PlixTagColor _selectedColor;
  bool _saving = false;

  static const List<String> _allEmojis = [
    '🍉', '☕', '🌶️', '🥑', '🍩', '🍕', '📚', '✏️', '📐', '🔬', '🧪', '🎧', '💡', '🗂️', '🌙', '🍁', '🌻', '🌵', '🌸', '🌊',
    '🐢', '🦊', '🐙', '🐝', '🐼', '🦁', '⭐', '🍄', '🥭', '🍋', '🐸', '🐳', '⚽', '🎨', '🎸', '🎲', '🚀', '🪐', '🎯', '🧩'
  ];

  static const List<String> _tagColorKeys = [
    'butter', 'apricot', 'coral', 'aqua', 'sky',
    'iris', 'sand', 'teal', 'night', 'cocoa'
  ];

  @override
  void initState() {
    super.initState();
    _selectedEmoji = widget.session.tagEmoji ?? '🐝';
    final colourName = widget.session.tagColour ?? 'coral';
    _selectedColor = PlixTagColors.byId(colourName);

    final initialHandle = widget.session.tagHandle ?? '@davidsokeye';
    _handleController = TextEditingController(text: initialHandle.replaceFirst('@', ''));
    _handleController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _handleController.dispose();
    super.dispose();
  }

  void _onSave() async {
    final raw = _handleController.text.trim();
    if (raw.isEmpty) return;

    final handle = '@$raw';
    setState(() => _saving = true);

    widget.session.setTag(
      emoji: _selectedEmoji,
      colour: _selectedColor.id,
      handle: handle,
    );

    try {
      await SupabaseService.updateProfileTag(
        handle: handle,
        emoji: _selectedEmoji,
        color: _selectedColor.id,
      );
    } catch (e) {
      debugPrint('Tag save DB notice: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }

    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final rawHandle = _handleController.text.trim();
    final handleDisplay = rawHandle.isNotEmpty ? '@$rawHandle' : '@handle';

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
          widget.isEdit ? 'Edit your Tag' : '',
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
                    if (!widget.isEdit) ...[
                      Text(
                        'Create your Tag',
                        style: PlixType.headlineLarge.copyWith(
                          color: px.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 28,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Your Tag is how people see you: a handle, an emoji and a colour. Never your real name.',
                        style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontSize: 14, height: 1.35),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Slanted Live Tag Preview
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Transform.rotate(
                          angle: PlixTilt.tagRadians, // -8 degrees
                          child: Container(
                            height: 64,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: _selectedColor.bg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: _selectedColor.bg.withValues(alpha: 0.4),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_selectedEmoji, style: const TextStyle(fontSize: 30, height: 1)),
                                const SizedBox(width: 10),
                                Text(
                                  handleDisplay,
                                  style: PlixType.titleLarge.copyWith(
                                    color: _selectedColor.on,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 22,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Handle Section
                    Text(
                      'Handle',
                      style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _handleController,
                      style: PlixType.titleMedium.copyWith(
                        color: px.ink,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: px.cardBg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        prefixIcon: Padding(
                          padding: const EdgeInsets.only(left: 16, right: 6),
                          child: Text(
                            '@',
                            style: PlixType.titleMedium.copyWith(
                              color: px.inkMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                        hintText: 'handle',
                        hintStyle: PlixType.titleMedium.copyWith(color: px.inkMuted, fontSize: 16),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: px.hairline, width: 1.2),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: px.hairline, width: 1.2),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: px.ink, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(PhosphorIconsFill.checkCircle, color: Color(0xFF2E7D32), size: 16),
                        const SizedBox(width: 6),
                        Text(
                          '$handleDisplay is yours.',
                          style: const TextStyle(color: Color(0xFF2E7D32), fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Colour Section
                    Text(
                      'Colour',
                      style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    // 10 colours in 2 rows of 5
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final swatchWidth = (constraints.maxWidth - (4 * 12)) / 5;
                        return Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: _tagColorKeys.take(5).map((key) {
                                return _buildSwatch(key, swatchWidth, px);
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: _tagColorKeys.skip(5).take(5).map((key) {
                                return _buildSwatch(key, swatchWidth, px);
                              }).toList(),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Emoji Section
                    Text(
                      'Emoji',
                      style: PlixType.titleSmall.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    // 2-row horizontally scrolling emoji grid
                    SizedBox(
                      height: 110,
                      child: GridView.builder(
                        scrollDirection: Axis.horizontal,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1.0,
                        ),
                        itemCount: _allEmojis.length,
                        itemBuilder: (context, index) {
                          final emo = _allEmojis[index];
                          final isSelected = emo == _selectedEmoji;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedEmoji = emo),
                            child: Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected ? px.primary.withValues(alpha: 0.1) : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: isSelected
                                    ? Border.all(color: px.primary, width: 2)
                                    : null,
                              ),
                              child: Text(
                                emo,
                                style: const TextStyle(fontSize: 26),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),

            // Bottom Bar with Done Button on Right
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: px.ground,
                border: Border(top: BorderSide(color: px.hairline)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: (rawHandle.isNotEmpty && !_saving) ? _onSave : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: px.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(
                            widget.isEdit ? 'Save' : 'Done',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwatch(String key, double size, PlixThemeData px) {
    final c = PlixTagColors.byId(key);
    final isSelected = c.id == _selectedColor.id;

    return GestureDetector(
      onTap: () => setState(() => _selectedColor = c),
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: px.primary, width: 2)
              : null,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: c.bg,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: isSelected
              ? Icon(PhosphorIconsBold.check, color: c.on, size: 20)
              : null,
        ),
      ),
    );
  }
}
