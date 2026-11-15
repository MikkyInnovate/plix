import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/mock_data.dart';
import '../../data/models/models.dart';

/// S51 · How points work (Images 3, 4, 5, 6 from prototype)
/// Features the sequential animated hero meter ("5 people = 1 point"),
/// 3-step point earning cards, fair play rules with illustrations,
/// and the detailed "Needs a fix / Removed" guidelines.
class S51HowPointsWorkScreen extends StatefulWidget {
  const S51HowPointsWorkScreen({super.key});

  @override
  State<S51HowPointsWorkScreen> createState() => _S51HowPointsWorkScreenState();
}

class _S51HowPointsWorkScreenState extends State<S51HowPointsWorkScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _meterAnim;

  // 5 openers from prototype data: tolu, ade, kemi, chidi, wanjiru
  late final List<PlixProfile> _openers;

  @override
  void initState() {
    super.initState();
    _openers = [
      MockData.people['tolu'] ?? const PlixProfile(handle: '@tolu', emoji: '🐝', colorId: 'butter'),
      MockData.people['ade'] ?? const PlixProfile(handle: '@ade', emoji: '🍊', colorId: 'coral'),
      MockData.people['kemi'] ?? const PlixProfile(handle: '@kemi', emoji: '🧪', colorId: 'teal'),
      MockData.people['chidi'] ?? const PlixProfile(handle: '@chidi', emoji: '🐢', colorId: 'aqua'),
      MockData.people['wanjiru'] ?? const PlixProfile(handle: '@wanjiru', emoji: '🎻', colorId: 'iris'),
    ];

    _meterAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Play hero meter entrance animation on mount
    _meterAnim.forward(from: 0.0);
  }

  @override
  void dispose() {
    _meterAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(PhosphorIconsRegular.arrowLeft, color: Colors.black, size: 24),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'How points work',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          children: [
            // 1. Hero Meter Card with Sequential Animation (Image 3)
            AnimatedBuilder(
              animation: _meterAnim,
              builder: (context, _) => _buildHeroMeter(),
            ),
            const SizedBox(height: 24),

            // 2. Section: How a point is earned (Image 3)
            const Text(
              'How a point is earned',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),

            // Step 1: Wide card with airplane
            _buildStep1Card(),
            const SizedBox(height: 12),

            // Step 2 & 3: Row of two cards
            Row(
              children: [
                Expanded(
                  child: _buildStepCard(
                    stepNum: 2,
                    title: 'It goes live',
                    desc: 'After review, or after 7 days live with no upheld report.',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStepCard(
                    stepNum: 3,
                    title: '5 different people open it',
                    desc: "That's 1 point. Each resource earns 1 point.",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 3. Section: Fair play (Images 3 & 4)
            const Text(
              'Fair play',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),

            // Fair play 1: Each person counts once (Image 3, 4)
            _buildEachPersonCountsOnceCard(),
            const SizedBox(height: 12),

            // Fair play 2: New phones that only open one person's work (Image 4)
            _buildDiscRuleCard(
              icon: PhosphorIconsRegular.prohibit,
              title: "New phones that only open one person's work don't count",
              desc: 'This keeps the wall fair for everyone.',
            ),
            const SizedBox(height: 12),

            // Fair play 3 & 4: Copies don't earn points / Removed resources lose their point (Image 4)
            Row(
              children: [
                Expanded(
                  child: _buildIllustrationRuleCard(
                    assetPath: 'assets/images/illustrations/copies.svg',
                    title: "Copies don't earn points",
                    desc: 'If someone already shared it, the first one keeps the point.',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildIllustrationRuleCard(
                    assetPath: 'assets/images/illustrations/removed.svg',
                    title: 'Removed resources lose their point',
                    desc: 'If moderators remove something, its point goes too.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Fair play 5: Making it private keeps the point (Image 4)
            _buildDiscRuleCard(
              icon: PhosphorIconsRegular.globe,
              title: 'Making it private keeps the point',
              desc: 'The people it already helped still count.',
            ),
            const SizedBox(height: 24),

            // 4. Section: This month and all time (Image 5)
            const Text(
              'This month and all time',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _buildSimpleInfoCard(
                    title: 'This month',
                    desc: 'Counts points earned since the 1st.',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSimpleInfoCard(
                    title: 'All time',
                    desc: "Counts every point you've earned.",
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // 5. Section: Why something needs a fix or is removed (Images 5 & 6)
            const Text(
              'Why something needs a fix or is removed',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'We always tell you which reason applies, and what to change when it can be fixed.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 16),

            // Needs a fix
            const Text(
              'Needs a fix',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 12),

            _buildActionItem(
              icon: PhosphorIconsRegular.pencilSimple,
              title: 'Details are missing or wrong',
              desc: 'Like the course code, subject or university. Fix them, then publish again.',
            ),
            const SizedBox(height: 14),

            _buildActionItem(
              icon: PhosphorIconsRegular.scan,
              title: 'Pages are hard to read',
              desc: 'Scan blurry or dark pages again, then publish again.',
            ),
            const SizedBox(height: 22),

            // Removed
            const Text(
              'Removed',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 12),

            _buildActionItem(
              icon: PhosphorIconsRegular.copyright,
              title: "Copyright, or it's being sold",
              desc: "If it's sold, it can't be shared here.",
            ),
            const SizedBox(height: 14),

            _buildActionItem(
              icon: PhosphorIconsRegular.user,
              title: 'Personal information',
              desc: "Someone's phone number, address or ID.",
            ),
            const SizedBox(height: 14),

            _buildActionItem(
              icon: PhosphorIconsRegular.prohibit,
              title: 'Unsafe or offensive',
              desc: '',
            ),
            const SizedBox(height: 14),

            _buildActionItem(
              icon: PhosphorIconsRegular.files,
              title: 'Duplicate or spam',
              desc: 'If it is already on Plix, the first one stays.',
            ),
            const SizedBox(height: 14),

            const Text(
              'A removed resource loses its point.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF888888),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 1. Hero Meter Card with Sequential Animation:
  /// - Each of the 5 icons lands on the container one after the other
  /// - Then the "1" token fills up in black with white text!
  Widget _buildHeroMeter() {
    final t = _meterAnim.value; // 0.0 -> 1.0

    // Stagger thresholds for the 5 slots:
    // Slot 0: arrives at 0.12
    // Slot 1: arrives at 0.28
    // Slot 2: arrives at 0.44
    // Slot 3: arrives at 0.60
    // Slot 4: arrives at 0.76
    // Token paid fills black at 0.88
    final slotProgress = [
      ((t - 0.08) / 0.16).clamp(0.0, 1.0),
      ((t - 0.24) / 0.16).clamp(0.0, 1.0),
      ((t - 0.40) / 0.16).clamp(0.0, 1.0),
      ((t - 0.56) / 0.16).clamp(0.0, 1.0),
      ((t - 0.72) / 0.16).clamp(0.0, 1.0),
    ];
    final isPaid = t >= 0.86;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The Row: 5 slots = 1 token
          Row(
            children: [
              // 5 Slots
              ...List.generate(5, (index) {
                final p = slotProgress[index];
                final person = _openers[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _buildMeterSlot(person, p),
                );
              }),
              const SizedBox(width: 4),

              // = sign
              const Text(
                '=',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4A4A4A),
                ),
              ),
              const SizedBox(width: 10),

              // "1" Token that fills up in black with text turning white!
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isPaid ? const Color(0xFF1E1E1E) : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  '1',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: isPaid ? Colors.white : const Color(0xFF888888),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Title
          const Text(
            '5 people = 1 point',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 6),

          // Subtitle
          const Text(
            'You earn a point when 5 people open something you shared.',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF6B7280),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeterSlot(PlixProfile person, double progress) {
    Color bg;
    switch (person.colorId) {
      case 'butter':
        bg = const Color(0xFFFBBF24);
        break;
      case 'coral':
      case 'apricot':
        bg = const Color(0xFFF87171);
        break;
      case 'teal':
        bg = const Color(0xFF0D9488);
        break;
      case 'aqua':
        bg = const Color(0xFF38BDF8);
        break;
      case 'iris':
        bg = const Color(0xFF818CF8);
        break;
      default:
        bg = const Color(0xFFFBBF24);
    }

    final scale = Curves.easeOutBack.transform(progress);
    final opacity = progress.clamp(0.0, 1.0);

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: progress > 0.05
          ? Transform.scale(
              scale: scale,
              child: Opacity(
                opacity: opacity,
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    person.emoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildStep1Card() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          // Paper Airplane Art
          SvgPicture.asset(
            'assets/images/illustrations/plane.svg',
            width: 58,
            height: 58,
            placeholderBuilder: (_) => const Icon(
              PhosphorIconsRegular.paperPlaneTilt,
              size: 40,
              color: Color(0xFF818CF8),
            ),
          ),
          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStepBadge(1),
                const SizedBox(height: 8),
                const Text(
                  'Publish something that helped you',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Notes, past questions or a handout, from your Library.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard({
    required int stepNum,
    required String title,
    required String desc,
  }) {
    return Container(
      height: 160,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStepBadge(stepNum),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF6B7280),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepBadge(int n) {
    return Container(
      width: 24,
      height: 24,
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '$n',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildEachPersonCountsOnceCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Illustration: 🐝 🐝 -> 🐝 [ ][ ][ ][ ]
          Row(
            children: [
              _buildMiniAvatarBox('🐝', const Color(0xFFFBBF24)),
              const SizedBox(width: 4),
              _buildMiniAvatarBox('🐝', const Color(0xFFFBBF24)),
              const SizedBox(width: 8),
              const Icon(
                PhosphorIconsRegular.arrowRight,
                size: 16,
                color: Color(0xFF888888),
              ),
              const SizedBox(width: 8),
              _buildMiniAvatarBox('🐝', const Color(0xFFFBBF24)),
              const SizedBox(width: 4),
              _buildMiniEmptyBox(),
              const SizedBox(width: 4),
              _buildMiniEmptyBox(),
              const SizedBox(width: 4),
              _buildMiniEmptyBox(),
              const SizedBox(width: 4),
              _buildMiniEmptyBox(),
            ],
          ),
          const SizedBox(height: 14),

          const Text(
            'Each person counts once',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Opening it again, or on two phones, still counts as one.',
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniAvatarBox(String emoji, Color bg) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: const TextStyle(fontSize: 16)),
    );
  }

  Widget _buildMiniEmptyBox() {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
    );
  }

  Widget _buildDiscRuleCard({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.black, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIllustrationRuleCard({
    required String assetPath,
    required String title,
    required String desc,
  }) {
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            assetPath,
            height: 52,
            placeholderBuilder: (_) => const Icon(
              PhosphorIconsRegular.file,
              size: 40,
              color: Color(0xFF38BDF8),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6B7280),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleInfoCard({
    required String title,
    required String desc,
  }) {
    return Container(
      height: 110,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF6B7280),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: Color(0xFFF7F7F8),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: Colors.black),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              if (desc.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF6B7280),
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
