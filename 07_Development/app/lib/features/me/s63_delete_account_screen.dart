import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';
import '../../ui/plix_state.dart';

enum _Public { remove, keep }

/// S63 · Delete account: say what is lost, choose what happens to public resources, type DELETE.
class S63DeleteAccountScreen extends StatefulWidget {
  const S63DeleteAccountScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S63DeleteAccountScreen> createState() => _S63DeleteAccountScreenState();
}

class _S63DeleteAccountScreenState extends State<S63DeleteAccountScreen> {
  final TextEditingController _typed = TextEditingController();
  _Public? _pick;
  bool _busy = false;
  bool _failed = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _typed.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ok = await widget.session.deleteAccount(keepPublic: _pick == _Public.keep);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = !ok;
      _done = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final fade = PlixMotion.of(PlixMotion.stateChange, reduce: MediaQuery.disableAnimationsOf(context));
    return PopScope(
      canPop: !_done,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) context.go(R.s30);
      },
      child: Scaffold(
        backgroundColor: px.background,
        body: AnimatedSwitcher(
          duration: fade.duration,
          switchInCurve: fade.curve,
          child: _done ? _after(context) : _form(context),
        ),
      ),
    );
  }

  Widget _after(BuildContext context) => SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: PlixSpace.s10),
            child: PlixState(
              art: 's63-deleted',
              headline: 'Your account is deleted.',
              body: 'Private files are cleared within 24 h. You can keep exploring Plix without an account.',
              actions: [PlixQuietButton(dark: true, label: 'Continue', onTap: () => context.go(R.s30))],
            ),
          ),
        ),
      );

  /// The radio rows carry their own inset.
  static Widget _inset(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: PlixSpace.insetScreen), child: child);

  Widget _form(BuildContext context) {
    final px = PlixTheme.of(context);
    final typed = _typed.text;
    final ready = _pick != null && typed == 'DELETE' && !_busy;
    final wrong = typed.length >= 'DELETE'.length && typed != 'DELETE';
    const gap = SizedBox(height: PlixSpace.s7);
    return Column(
      children: [
        AppBar(
          toolbarHeight: PlixC.appBarHeight,
          leading: IconButton(tooltip: 'Back to Settings', icon: Icon(PlixIcons.back, color: px.ink), onPressed: () => context.pop()),
          titleSpacing: PlixC.appBarTitleGap,
          title: Text('Delete account', style: PlixType.headlineSmall.copyWith(color: px.ink)),
        ),
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.only(top: PlixSpace.s6, bottom: PlixSpace.s8 + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              if (_failed) ...[
                _inset(const PlixErrorBanner(message: 'Your account wasn’t deleted. Check your connection and try again.')),
                gap,
              ],
              _inset(Text(
                'This removes your Tag and your private documents from Plix. This can’t be undone.',
                style: PlixType.bodyLarge.copyWith(color: px.inkMuted),
              )),
              gap,
              _inset(Semantics(
                header: true,
                child: Text('What should happen to your public resources?', style: PlixType.titleSmall.copyWith(color: px.ink)),
              )),
              const SizedBox(height: PlixSpace.s2),
              PlixRadioRow<_Public>(
                label: 'Remove them',
                helper: 'They leave Explore and their links stop working.',
                value: _Public.remove,
                groupValue: _pick,
                onChanged: (v) => setState(() => _pick = v),
              ),
              PlixRadioRow<_Public>(
                label: 'Keep them as “Deleted user”',
                helper: 'Students can still find and download them.',
                value: _Public.keep,
                groupValue: _pick,
                onChanged: (v) => setState(() => _pick = v),
              ),
              gap,
              _inset(TextField(
                controller: _typed,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Type DELETE to confirm',
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  errorText: wrong ? 'Type DELETE in capital letters.' : null,
                ),
              )),
              gap,
              _inset(FilledButton(
                onPressed: ready ? _go : null,
                style: PlixButtonStyles.danger(context).merge(
                  FilledButton.styleFrom(minimumSize: const Size.fromHeight(PlixC.buttonHeight)),
                ),
                child: Text(_busy ? 'Deleting…' : 'Delete account'),
              )),
            ],
          ),
        ),
      ],
    );
  }
}
