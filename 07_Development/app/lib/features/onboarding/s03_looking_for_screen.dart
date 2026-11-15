import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';

/// S03 · What are you looking for?
class S03LookingForScreen extends StatefulWidget {
  const S03LookingForScreen({super.key, required this.session, this.isEdit = false});

  final AppSession session;
  final bool isEdit;

  @override
  State<S03LookingForScreen> createState() => _S03LookingForScreenState();
}

class _S03LookingForScreenState extends State<S03LookingForScreen> {
  final List<String> _options = const [
    'Past questions',
    'Lecture notes',
    'Study materials',
    'Textbooks',
    'Other',
  ];

  final Set<String> _selected = {};

  @override
  void initState() {
    super.initState();
    if (widget.session.chosenLookingFor.isNotEmpty) {
      _selected.addAll(widget.session.chosenLookingFor);
    } else {
      _selected.add('Past questions');
      _selected.add('Lecture notes');
    }
  }

  void _toggleOption(String opt) {
    setState(() {
      if (_selected.contains(opt)) {
        if (_selected.length > 1) {
          _selected.remove(opt);
        }
      } else {
        _selected.add(opt);
      }
    });
  }

  void _onContinue() {
    widget.session.setChosenLookingFor(_selected.toList());
    if (widget.isEdit) {
      context.pop();
    } else {
      context.push(R.s04);
    }
  }

  void _onSkip() {
    context.push(R.s04);
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: px.ground,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top navigation row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(PhosphorIconsRegular.arrowLeft, color: px.ink),
                    onPressed: () => context.pop(),
                  ),
                  if (widget.isEdit) ...[
                    const SizedBox(width: 8),
                    Text('Interests', style: PlixType.titleLarge.copyWith(color: px.ink)),
                  ],
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Illustration
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: SvgPicture.asset(
                          'assets/images/illustrations/s03-looking-for${dark ? "-dark" : ""}.svg',
                          width: 130,
                          height: 130,
                          placeholderBuilder: (_) => Icon(
                            PhosphorIconsRegular.books,
                            size: 90,
                            color: px.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      'What are you looking for?',
                      style: PlixType.headlineMedium.copyWith(
                        color: px.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'We sort these to the top of your course shelves.',
                      style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                    ),
                    const SizedBox(height: 24),

                    // Options list
                    ..._options.map((opt) {
                      final isSelected = _selected.contains(opt);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () => _toggleOption(opt),
                          borderRadius: BorderRadius.circular(PlixRadius.card),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                            decoration: BoxDecoration(
                              color: px.cardBg,
                              borderRadius: BorderRadius.circular(PlixRadius.card),
                              border: Border.all(
                                color: isSelected ? px.primary : px.lineStrong,
                                width: isSelected ? 2.0 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    opt,
                                    style: PlixType.titleMedium.copyWith(
                                      color: px.ink,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    PhosphorIconsFill.checkCircle,
                                    color: px.primary,
                                    size: 22,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // Bottom action bar (Skip & Continue)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              decoration: BoxDecoration(
                color: px.ground,
                border: Border(top: BorderSide(color: px.hairline, width: 0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (!widget.isEdit)
                    TextButton(
                      onPressed: _onSkip,
                      child: Text(
                        'Skip',
                        style: PlixType.titleMedium.copyWith(color: px.inkMuted),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  ElevatedButton(
                    onPressed: _selected.isNotEmpty ? _onContinue : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: px.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: px.surfaceContainerLow,
                      disabledForegroundColor: px.inkMuted,
                      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(PlixRadius.full),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      widget.isEdit ? 'Save' : 'Continue',
                      style: PlixType.titleMedium.copyWith(fontWeight: FontWeight.w600),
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
}
