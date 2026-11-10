import 'package:flutter/material.dart';
import 'package:plix_design_system/plix_design_system.dart';

/// Stand-in for a screen whose design isn't approved yet. No feature UI:
/// it names the screen so the router shell can be walked end to end.
/// Every one is replaced in Phase 07 step 2, feature by feature.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({super.key, required this.screenId, required this.name, this.params = const {}});

  final String screenId;
  final String name;
  final Map<String, String> params;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(PlixSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(screenId, style: type.headlineMedium),
              const SizedBox(height: PlixSpace.s2),
              Text('Placeholder. Design in Phase 06.', style: type.bodyMedium),
              if (params.isNotEmpty) ...[
                const SizedBox(height: PlixSpace.s2),
                Text(params.entries.map((e) => '${e.key}: ${e.value}').join(' · '), style: type.bodySmall),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
