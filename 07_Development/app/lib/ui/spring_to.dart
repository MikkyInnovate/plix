import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Springs a number to [to] whenever it changes, from wherever it is. Remove animations: it is just there.
class SpringTo extends StatefulWidget {
  const SpringTo({super.key, required this.to, required this.spring, required this.builder, this.from, this.child});

  final double to;

  /// Where it starts the first time; defaults to [to].
  final double? from;
  final SpringDescription spring;
  final Widget Function(BuildContext context, double value, Widget? child) builder;
  final Widget? child;

  @override
  State<SpringTo> createState() => _SpringToState();
}

class _SpringToState extends State<SpringTo> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController.unbounded(vsync: this, value: widget.from ?? widget.to);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ready) _go();
    _ready = true;
  }

  @override
  void didUpdateWidget(SpringTo old) {
    super.didUpdateWidget(old);
    if (old.to != widget.to) _go();
  }

  void _go() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = widget.to;
    } else if (_c.value != widget.to) {
      _c.animateWith(SpringSimulation(widget.spring, _c.value, widget.to, _c.velocity, snapToEnd: true));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AnimatedBuilder(animation: _c, child: widget.child, builder: (context, child) => widget.builder(context, _c.value, child));
}
