import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../data/mock_data.dart';

/// S17 · File Requests from classmates
class S17RequestsScreen extends StatefulWidget {
  const S17RequestsScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S17RequestsScreen> createState() => _S17RequestsScreenState();
}

class _S17RequestsScreenState extends State<S17RequestsScreen> {
  final List<Map<String, dynamic>> _requests = [
    {
      'id': 'req1',
      'from': MockData.people['tolu']!,
      'course': 'MTH 101',
      'message': 'Do you have week 4 and 5 notes from Dr. Alabi’s lecture?',
      'date': 'Yesterday',
    },
    {
      'id': 'req2',
      'from': MockData.people['kemi']!,
      'course': 'CHM 101',
      'message': 'Looking for the practical diagram pages from Friday.',
      'date': '2 days ago',
    },
  ];

  void _respond(int index, bool accept) {
    final req = _requests[index];
    setState(() {
      _requests.removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(accept ? 'Accepted request from ${req['from'].handle}' : 'Declined request'),
      ),
    );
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
        title: Text('Requests', style: PlixType.titleLarge.copyWith(color: px.ink)),
      ),
      body: SafeArea(
        child: _requests.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(PhosphorIconsRegular.tray, size: 64, color: px.inkMuted),
                      const SizedBox(height: 16),
                      Text('No requests waiting', style: PlixType.titleMedium.copyWith(color: px.ink)),
                      const SizedBox(height: 6),
                      Text(
                        'When classmates ask for your notes, their requests will appear here.',
                        textAlign: TextAlign.center,
                        style: PlixType.bodyMedium.copyWith(color: px.inkMuted),
                      ),
                    ],
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _requests.length,
                itemBuilder: (context, index) {
                  final req = _requests[index];
                  final person = req['from'];

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: px.cardBg,
                        borderRadius: BorderRadius.circular(PlixRadius.card),
                        border: Border.all(color: px.hairline),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              PlixTagAvatar(
                                emoji: person.emoji,
                                color: PlixTagColors.byId(person.colorId),
                                handle: person.handle,
                                size: 32,
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    person.handle,
                                    style: PlixType.labelMedium.copyWith(color: px.ink, fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    '${req['course']} · ${req['date']}',
                                    style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            req['message'] as String,
                            style: PlixType.bodyMedium.copyWith(color: px.ink),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              ElevatedButton(
                                onPressed: () => _respond(index, true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: px.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                                  elevation: 0,
                                ),
                                child: const Text('Send notes'),
                              ),
                              const SizedBox(width: 8),
                              OutlinedButton(
                                onPressed: () => _respond(index, false),
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                                ),
                                child: const Text('Decline'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

