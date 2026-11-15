import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:plix_design_system/plix_design_system.dart';

import '../../core/session.dart';
import '../../router/routes.dart';

/// S62 · Settings Screen
class S62SettingsScreen extends StatefulWidget {
  const S62SettingsScreen({super.key, required this.session});

  final AppSession session;

  @override
  State<S62SettingsScreen> createState() => _S62SettingsScreenState();
}

class _S62SettingsScreenState extends State<S62SettingsScreen> {
  String _selectedIconKey = 'plix';
  String _appearanceMode = 'system'; // 'light' | 'system' | 'dark'
  String _whoCanSend = 'anyone'; // 'anyone' | 'accepted' | 'none'

  // Notifications
  bool _notifFilesSent = true;
  bool _notifSendRequests = true;
  bool _notifPubUpdates = true;
  bool _notifHelped = true;
  bool _notifTop10 = true;
  bool _notifEarnedIcons = true;

  // Backup & Scanning
  bool _wifiOnlySync = true;
  bool _textModeDefault = false;

  final List<Map<String, dynamic>> _iconList = [
    {
      'key': 'plix',
      'name': 'Plix',
      'asset': 'assets/images/logo/app-icon/play-store-icon-512.png',
      'unlocked': true,
      'progress': '',
      'need': 0,
      'total': 'default',
      'desc': 'Default icon',
    },
    {
      'key': 'peek',
      'name': 'Peek',
      'asset': 'assets/images/app_icons/v3-tag/png/01-peek-512.png',
      'unlocked': false,
      'progress': '0 of 1 published',
      'need': 1,
      'total': 'published',
      'desc': 'Earn this icon by publishing 1 resource. Resources count once they go live. Making one private later still counts.',
    },
    {
      'key': 'blep',
      'name': 'Blep',
      'asset': 'assets/images/app_icons/v3-tag/png/02-blep-512.png',
      'unlocked': false,
      'progress': '0 of 5 students',
      'need': 5,
      'total': 'helped',
      'desc': 'Earn this icon by helping 5 students. Students helped counts everyone who opened something you shared. It never goes down.',
    },
    {
      'key': 'wink',
      'name': 'Wink',
      'asset': 'assets/images/app_icons/v1-flat/png/03-wink-512.png',
      'unlocked': false,
      'progress': '0 of 5 files',
      'need': 5,
      'total': 'sent',
      'desc': 'Earn this icon by sending 5 files. Every file you send to a handle counts.',
    },
    {
      'key': 'dogear',
      'name': 'Dog-ear',
      'asset': 'assets/images/app_icons/v3-tag/png/04-dogear-512.png',
      'unlocked': false,
      'progress': '0 of 10 published',
      'need': 10,
      'total': 'published',
      'desc': 'Earn this icon by publishing 10 resources. Resources count once they go live.',
    },
    {
      'key': 'chill',
      'name': 'Chill',
      'asset': 'assets/images/app_icons/v3-tag/png/05-chill-512.png',
      'unlocked': false,
      'progress': '0 of 100 pages',
      'need': 100,
      'total': 'pages',
      'desc': 'Earn this icon by scanning 100 pages. Every page you save from the scanner counts.',
    },
    {
      'key': 'aww',
      'name': 'Aww',
      'asset': 'assets/images/app_icons/v3-tag/png/06-aww-512.png',
      'unlocked': false,
      'progress': '0 of 100 students',
      'need': 100,
      'total': 'helped',
      'desc': 'Earn this icon by helping 100 students. It never goes down.',
    },
  ];

  void _showEarnSheet(Map<String, dynamic> iconInfo) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final px = PlixTheme.of(ctx);
        return Container(
          decoration: BoxDecoration(
            color: px.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(PlixRadius.card)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: px.inkMuted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Binder sticker art with purple "P" icon
              Center(
                child: SvgPicture.asset(
                  'assets/images/illustrations/s62-icon-slot.svg',
                  width: 90,
                  height: 90,
                  placeholderBuilder: (_) => Icon(PhosphorIconsRegular.bookmarkSimple, size: 70, color: px.primary),
                ),
              ),
              const SizedBox(height: 16),

              // Title: Earn the [Name] icon
              Text(
                'Earn the ${iconInfo['name']} icon',
                textAlign: TextAlign.center,
                style: PlixType.titleLarge.copyWith(
                  color: px.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 8),

              // Body
              Text(
                iconInfo['desc'] as String,
                textAlign: TextAlign.center,
                style: PlixType.bodyMedium.copyWith(color: px.inkMuted, fontSize: 14, height: 1.35),
              ),
              const SizedBox(height: 20),

              // Progress Bar
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: 0.0,
                      minHeight: 8,
                      backgroundColor: px.surfaceContainerLow,
                      valueColor: AlwaysStoppedAnimation<Color>(px.primary),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    iconInfo['progress'] as String,
                    style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Black "Share notes" pill button
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.go('/library');
                },
                icon: const Icon(PhosphorIconsRegular.uploadSimple, size: 18, color: Colors.white),
                label: const Text(
                  'Share notes',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1C1B1F),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(PlixRadius.full)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showBlockedDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final px = PlixTheme.of(ctx);
        return AlertDialog(
          backgroundColor: px.cardBg,
          title: Text('Blocked handles', style: TextStyle(color: px.ink, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text('@spammer_bot', style: TextStyle(color: px.ink)),
                trailing: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Unblock'),
                ),
              ),
              ListTile(
                title: Text('@unwanted_sender', style: TextStyle(color: px.ink)),
                trailing: TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Unblock'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final isGuest = !widget.session.signedIn;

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
          'Settings',
          style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            // APP ICON SECTION (Image 5)
            _buildSectionHeader('App icon', px),
            if (isGuest)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'Icons members earn',
                  style: PlixType.bodySmall.copyWith(color: px.inkMuted),
                ),
              ),
            const SizedBox(height: 6),

            // Horizontal scrolling row of App Icon Tiles
            SizedBox(
              height: 104,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _iconList.length,
                itemBuilder: (context, index) {
                  final item = _iconList[index];
                  final isUnlocked = item['unlocked'] as bool;
                  final isSelected = _selectedIconKey == item['key'];
                  final progressText = item['progress'] as String;

                  return GestureDetector(
                    onTap: () {
                      if (isUnlocked) {
                        setState(() => _selectedIconKey = item['key'] as String);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('App icon changed to ${item['name']}')),
                        );
                      } else {
                        _showEarnSheet(item);
                      }
                    },
                    child: Container(
                      width: 78,
                      margin: const EdgeInsets.only(right: 12),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            alignment: Alignment.topRight,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.08),
                                      blurRadius: 6,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.asset(
                                    item['asset'] as String,
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: px.primaryContainer,
                                      child: Icon(PhosphorIconsRegular.sparkle, color: px.primary),
                                    ),
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Container(
                                  width: 18,
                                  height: 18,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF2E7D32),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(PhosphorIconsBold.check, color: Colors.white, size: 12),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item['name'] as String,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: px.ink,
                            ),
                          ),
                          if (progressText.isNotEmpty)
                            Text(
                              progressText,
                              style: TextStyle(fontSize: 10, color: px.inkMuted),
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isGuest
                  ? 'Members earn icons by sharing, scanning and sending. Each one stays yours.'
                  : 'Your launcher may take a moment to show the new icon.',
              style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontSize: 13),
            ),
            const SizedBox(height: 24),

            // APPEARANCE SECTION (Image 5) - Bouncy Spring Capsule
            _buildSectionHeader('Appearance', px),
            const SizedBox(height: 10),
            _AppearanceSpringCapsule(
              currentMode: _appearanceMode,
              onModeChanged: (mode) => setState(() => _appearanceMode = mode),
            ),
            const SizedBox(height: 24),

            // WHO CAN SEND ME FILES (Image 5)
            if (!isGuest) ...[
              _buildSectionHeader('Who can send me files', px),
              const SizedBox(height: 10),
              _buildGroupedCard([
                _buildRadioTile(
                  title: 'Anyone',
                  subtitle: 'First-time senders go to Requests.',
                  selected: _whoCanSend == 'anyone',
                  onTap: () => setState(() => _whoCanSend = 'anyone'),
                  px: px,
                ),
                _buildDivider(px),
                _buildRadioTile(
                  title: "Only people I've accepted",
                  selected: _whoCanSend == 'accepted',
                  onTap: () => setState(() => _whoCanSend = 'accepted'),
                  px: px,
                ),
                _buildDivider(px),
                _buildRadioTile(
                  title: 'No one',
                  selected: _whoCanSend == 'none',
                  onTap: () => setState(() => _whoCanSend = 'none'),
                  px: px,
                ),
              ], px),
              const SizedBox(height: 12),

              // Blocked handles row
              _buildGroupedCard([
                ListTile(
                  leading: Icon(PhosphorIconsRegular.prohibit, color: px.ink),
                  title: Text('Blocked handles', style: TextStyle(color: px.ink, fontWeight: FontWeight.w600)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('2', style: TextStyle(color: px.inkMuted, fontSize: 15)),
                      const SizedBox(width: 4),
                      Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                    ],
                  ),
                  onTap: _showBlockedDialog,
                ),
              ], px),
              const SizedBox(height: 24),

              // NOTIFICATIONS (Image 7)
              _buildSectionHeader('Notifications', px),
              const SizedBox(height: 10),
              _buildGroupedCard([
                _buildSwitchTile(
                  icon: PhosphorIconsRegular.paperPlaneTilt,
                  title: 'Files sent to you',
                  value: _notifFilesSent,
                  onChanged: (v) => setState(() => _notifFilesSent = v),
                  px: px,
                ),
                _buildDivider(px),
                _buildSwitchTile(
                  icon: PhosphorIconsRegular.users,
                  title: 'Send requests',
                  value: _notifSendRequests,
                  onChanged: (v) => setState(() => _notifSendRequests = v),
                  px: px,
                ),
                _buildDivider(px),
                _buildSwitchTile(
                  icon: PhosphorIconsRegular.bell,
                  title: 'Publication updates',
                  subtitle: 'Live, needs a fix or removed',
                  value: _notifPubUpdates,
                  onChanged: (v) => setState(() => _notifPubUpdates = v),
                  px: px,
                ),
                _buildDivider(px),
                _buildSwitchTile(
                  icon: PhosphorIconsRegular.heart,
                  title: 'Your notes helped people',
                  value: _notifHelped,
                  onChanged: (v) => setState(() => _notifHelped = v),
                  px: px,
                ),
                _buildDivider(px),
                _buildSwitchTile(
                  icon: PhosphorIconsRegular.ranking,
                  title: 'Top 10 this month',
                  value: _notifTop10,
                  onChanged: (v) => setState(() => _notifTop10 = v),
                  px: px,
                ),
                _buildDivider(px),
                _buildSwitchTile(
                  icon: PhosphorIconsRegular.sparkle,
                  title: 'Earned icons',
                  value: _notifEarnedIcons,
                  onChanged: (v) => setState(() => _notifEarnedIcons = v),
                  px: px,
                ),
              ], px),
              const SizedBox(height: 6),
              Text('Plix never sends reminders.', style: PlixType.bodySmall.copyWith(color: px.inkMuted, fontSize: 13)),
              const SizedBox(height: 24),

              // BACKUP (Image 7)
              _buildSectionHeader('Backup', px),
              const SizedBox(height: 10),
              _buildGroupedCard([
                _buildSwitchTile(
                  icon: PhosphorIconsRegular.cloud,
                  title: 'Back up on Wi-Fi only',
                  value: _wifiOnlySync,
                  onChanged: (v) => setState(() => _wifiOnlySync = v),
                  px: px,
                ),
              ], px),
              const SizedBox(height: 24),
            ],

            // SCANNING (Image 7)
            _buildSectionHeader('Scanning', px),
            const SizedBox(height: 10),
            _buildGroupedCard([
              _buildSwitchTile(
                icon: PhosphorIconsRegular.textAa,
                title: 'Text mode by default',
                subtitle: 'Black and white pages, smaller files',
                value: _textModeDefault,
                onChanged: (v) => setState(() => _textModeDefault = v),
                px: px,
              ),
            ], px),
            const SizedBox(height: 24),

            // STORAGE (Image 8)
            _buildSectionHeader('Storage', px),
            const SizedBox(height: 10),
            _buildGroupedCard([
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: 0.12,
                        minHeight: 8,
                        backgroundColor: px.surfaceContainerLow,
                        valueColor: AlwaysStoppedAnimation<Color>(px.primary),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Plix uses 412 MB on this phone', style: TextStyle(color: px.inkMuted, fontSize: 13)),
                        Text('3.1 GB free', style: TextStyle(color: px.inkMuted, fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
            ], px),
            const SizedBox(height: 24),

            // ABOUT (Image 8)
            _buildSectionHeader('About', px),
            const SizedBox(height: 10),
            _buildGroupedCard([
              ListTile(
                leading: Icon(PhosphorIconsRegular.shieldCheck, color: px.ink),
                title: Text('Privacy', style: TextStyle(color: px.ink, fontWeight: FontWeight.w600)),
                trailing: Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Privacy policy opens in browser')),
                ),
              ),
              _buildDivider(px),
              ListTile(
                leading: Icon(PhosphorIconsRegular.fileText, color: px.ink),
                title: Text('Terms', style: TextStyle(color: px.ink, fontWeight: FontWeight.w600)),
                trailing: Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Terms of service opens in browser')),
                ),
              ),
            ], px),
            const SizedBox(height: 24),

            // ACCOUNT (Images 8 & 9)
            _buildSectionHeader('Account', px),
            const SizedBox(height: 10),
            if (!isGuest) ...[
              _buildGroupedCard([
                // Signed in as: Tag Chip
                ListTile(
                  leading: Icon(PhosphorIconsRegular.user, color: px.ink),
                  title: Text('Signed in as', style: TextStyle(color: px.ink, fontWeight: FontWeight.w600)),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: PlixTagColors.byId(widget.session.tagColour ?? 'coral').bg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(widget.session.tagEmoji ?? '🐝', style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          widget.session.tagHandle ?? '@davidsokeye',
                          style: TextStyle(
                            color: PlixTagColors.byId(widget.session.tagColour ?? 'coral').on,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _buildDivider(px),
                // Sign out
                ListTile(
                  leading: Icon(PhosphorIconsRegular.signOut, color: px.ink),
                  title: Text('Sign out', style: TextStyle(color: px.ink, fontWeight: FontWeight.w600)),
                  onTap: () {
                    widget.session.signOut();
                    context.pop();
                  },
                ),
                _buildDivider(px),
                // Delete account
                ListTile(
                  leading: Icon(PhosphorIconsRegular.trash, color: Colors.red.shade700),
                  title: Text('Delete account', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600)),
                  trailing: Icon(PhosphorIconsRegular.caretRight, size: 16, color: Colors.red.shade700),
                  onTap: () => context.push(R.s63),
                ),
              ], px),
            ] else ...[
              _buildGroupedCard([
                ListTile(
                  leading: Icon(PhosphorIconsRegular.signIn, color: px.ink),
                  title: Text('Sign in', style: TextStyle(color: px.ink, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Back up your notes and earn icons'),
                  trailing: Icon(PhosphorIconsRegular.caretRight, size: 16, color: px.inkMuted),
                  onTap: () {
                    context.push('${R.s05}?reason=backup');
                  },
                ),
              ], px),
            ],
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String text, PlixThemeData px) {
    return Text(
      text,
      style: PlixType.titleLarge.copyWith(color: px.ink, fontWeight: FontWeight.w700, fontSize: 18),
    );
  }

  Widget _buildGroupedCard(List<Widget> children, PlixThemeData px) {
    return Container(
      decoration: BoxDecoration(
        color: px.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: px.hairline),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildDivider(PlixThemeData px) {
    return Divider(height: 1, thickness: 1, color: px.hairline);
  }

  Widget _buildRadioTile({
    required String title,
    String? subtitle,
    required bool selected,
    required VoidCallback onTap,
    required PlixThemeData px,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: px.ink,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: px.inkMuted, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            if (selected)
              Icon(PhosphorIconsBold.check, color: px.primary, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required PlixThemeData px,
  }) {
    return SwitchListTile(
      secondary: Icon(icon, color: px.ink),
      title: Text(title, style: TextStyle(color: px.ink, fontWeight: FontWeight.w600, fontSize: 15)),
      subtitle: subtitle != null ? Text(subtitle, style: TextStyle(color: px.inkMuted, fontSize: 12)) : null,
      value: value,
      onChanged: onChanged,
      activeThumbColor: Colors.white,
      activeTrackColor: px.primary,
    );
  }
}

/// Bouncy Spring Appearance 3-way toggle capsule
/// When selected, the active theme expands with a spring simulation to show
/// both the icon and the text label, while inactive options contract to icon-only.
/// Features a tactile pressed-down bounce and an elastic sliding pill that never
/// interpolates shadow blur radius with overshoot curves (preventing assertion errors).
class _AppearanceSpringCapsule extends StatefulWidget {
  const _AppearanceSpringCapsule({
    required this.currentMode,
    required this.onModeChanged,
  });

  final String currentMode; // 'light' | 'system' | 'dark'
  final ValueChanged<String> onModeChanged;

  @override
  State<_AppearanceSpringCapsule> createState() => _AppearanceSpringCapsuleState();
}

class _AppearanceSpringCapsuleState extends State<_AppearanceSpringCapsule> {
  int? _pressedIndex;

  static const _modes = [
    {'key': 'light', 'label': 'Light', 'icon': PhosphorIconsRegular.sun, 'iconActive': PhosphorIconsFill.sun},
    {'key': 'system', 'label': 'System', 'icon': PhosphorIconsRegular.circleHalf, 'iconActive': PhosphorIconsFill.circleHalf},
    {'key': 'dark', 'label': 'Dark', 'icon': PhosphorIconsRegular.moon, 'iconActive': PhosphorIconsFill.moon},
  ];

  @override
  Widget build(BuildContext context) {
    final px = PlixTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    int selectedIndex = _modes.indexWhere((m) => m['key'] == widget.currentMode);
    if (selectedIndex < 0) selectedIndex = 1;

    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: px.surfaceContainerLow,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: px.hairline),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalWidth = constraints.maxWidth;
          const slotWidth = 52.0;
          final activeWidth = (totalWidth - (slotWidth * (_modes.length - 1))).clamp(slotWidth, totalWidth);
          final thumbLeft = (selectedIndex * slotWidth).clamp(0.0, totalWidth - activeWidth);

          return Stack(
            children: [
              // Sliding Active Card (Thumb) with Shadow - no blurRadius lerp to null, immune to overshoot crash!
              AnimatedPositioned(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutBack,
                left: thumbLeft,
                top: 0,
                bottom: 0,
                width: activeWidth,
                child: AnimatedScale(
                  scale: _pressedIndex != null ? 0.96 : 1.0,
                  duration: const Duration(milliseconds: 140),
                  curve: _pressedIndex != null ? Curves.easeOutCubic : Curves.easeOutBack,
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2C2C2E) : Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Interactive Option Items sitting over the sliding thumb
              Row(
                children: _modes.asMap().entries.map((entry) {
                  final i = entry.key;
                  final m = entry.value;
                  final isSelected = i == selectedIndex;
                  final isPressed = _pressedIndex == i;
                  final width = isSelected ? activeWidth : slotWidth;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (_) {
                      setState(() => _pressedIndex = i);
                      HapticFeedback.lightImpact();
                    },
                    onTapUp: (_) {
                      setState(() => _pressedIndex = null);
                      if (!isSelected) {
                        HapticFeedback.selectionClick();
                        widget.onModeChanged(m['key'] as String);
                      }
                    },
                    onTapCancel: () {
                      setState(() => _pressedIndex = null);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutBack,
                      width: width,
                      height: 44,
                      alignment: Alignment.center,
                      child: AnimatedScale(
                        scale: isPressed ? 0.90 : 1.0,
                        duration: const Duration(milliseconds: 140),
                        curve: isPressed ? Curves.easeOutCubic : Curves.easeOutBack,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected ? (m['iconActive'] as IconData) : (m['icon'] as IconData),
                              color: isSelected ? px.ink : px.inkMuted,
                              size: 20,
                            ),
                            ClipRect(
                              child: AnimatedAlign(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.centerLeft,
                                widthFactor: isSelected ? 1.0 : 0.0,
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 240),
                                  opacity: isSelected ? 1.0 : 0.0,
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: Text(
                                      m['label'] as String,
                                      style: TextStyle(
                                        color: px.ink,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.clip,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}
