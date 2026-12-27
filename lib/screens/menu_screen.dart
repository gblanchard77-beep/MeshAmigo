import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_connector.dart';
import '../connector/meshcore_protocol.dart';
import '../l10n/l10n.dart';
import '../utils/app_logger.dart';
import '../utils/main_navigation.dart';
import '../widgets/my_code.dart';
import '../widgets/node_info_sheet.dart';
import '../widgets/quick_actions.dart';
import '../widgets/quick_switch_bar.dart';
import '../widgets/update_button.dart';
import 'add_contact_screen.dart';
import 'app_settings_screen.dart';
import 'channel_chat_screen.dart';
import 'channels_screen.dart';
import 'device_info_screen.dart';
import 'discovery_screen.dart';
import 'node_name_screen.dart';
import 'radio_settings_screen.dart';
import 'settings_screen.dart';

/// Every feature in one place, each explained in plain words.
class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with ChannelActions<MenuScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) loadCommunities();
    });
  }

  void _open(Widget screen) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => screen),
  );

  void _say(String text) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _hello(MeshCoreConnector connector, {required bool far}) async {
    final sent = context.l10n.settings_advertisementSent;
    final failed = context.l10n.contacts_advertFailed;
    try {
      await connector.sendSelfAdvert(flood: far);
      if (mounted) _say(sent);
    } catch (e) {
      appLogger.error('Self advert failed: $e', tag: 'MenuScreen');
      if (mounted) _say(failed);
    }
  }

  void _setUpRepeater(MeshCoreConnector connector) {
    final repeaters = connector.contacts
        .where((c) => c.type == advTypeRepeater)
        .toList();
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(8),
          children: [
            if (repeaters.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(context.l10n.menu_noRepeater),
              ),
            for (final repeater in repeaters)
              ListTile(
                leading: const Icon(Icons.cell_tower),
                title: Text(repeater.name),
                onTap: () {
                  Navigator.pop(sheetContext);
                  showRepeaterLoginDialog(context, repeater);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _help() {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.menu_help),
        content: SingleChildScrollView(
          child: Text(
            [
              l10n.menu_help1,
              l10n.menu_help2,
              l10n.menu_help3,
              l10n.menu_help4,
              l10n.menu_help5,
            ].join('\n\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.common_ok),
          ),
        ],
      ),
    );
  }

  Widget _header(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  Widget _item(
    IconData icon,
    Color color,
    String title,
    String subtitle,
    VoidCallback? onTap,
  ) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    child: ListTile(
      enabled: onTap != null,
      leading: CircleAvatar(
        backgroundColor: onTap == null ? Colors.grey : color,
        foregroundColor: Colors.white,
        child: Icon(icon),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final connector = context.watch<MeshCoreConnector>();
    final on = connector.isConnected;
    final publics = connector.channels.where((c) => c.isPublicChannel);
    final public = publics.isEmpty ? null : publics.first;
    const blue = Color(0xFF0EA5E9);
    const green = Color(0xFF16A34A);
    const orange = Color(0xFFF97316);
    const purple = Color(0xFF8B5CF6);
    const slate = Color(0xFF64748B);

    return PopScope(
      canPop: !on,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.menu_title),
          centerTitle: true,
          automaticallyImplyLeading: false,
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            _header(l10n.menu_talk),
            _item(
              Icons.groups,
              blue,
              l10n.menu_group,
              l10n.menu_groupSub,
              public == null
                  ? null
                  : () => _open(ChannelChatScreen(channel: public)),
            ),
            _item(
              Icons.person,
              blue,
              l10n.menu_private,
              l10n.menu_privateSub,
              () => switchMainTab(context, mainTabContacts, from: mainTabMenu),
            ),
            _item(
              Icons.group_add,
              blue,
              l10n.menu_addGroup,
              l10n.menu_addGroupSub,
              on ? showAddChannelSheet : null,
            ),
            _item(
              Icons.person_add,
              blue,
              l10n.menu_addFriend,
              l10n.menu_addFriendSub,
              on ? () => _open(const AddContactScreen()) : null,
            ),
            _item(
              Icons.qr_code_2,
              blue,
              l10n.menu_myCode,
              l10n.menu_myCodeSub,
              canShowMyCode(connector) ? () => openMyCode(context) : null,
            ),
            _header(l10n.menu_find),
            _item(
              Icons.waving_hand,
              green,
              l10n.menu_hello,
              l10n.menu_helloSub,
              on ? () => _hello(connector, far: false) : null,
            ),
            _item(
              Icons.campaign,
              green,
              l10n.menu_helloFar,
              l10n.menu_helloFarSub,
              on ? () => _hello(connector, far: true) : null,
            ),
            _item(
              Icons.hearing,
              green,
              l10n.menu_nearby,
              l10n.menu_nearbySub,
              () => _open(const DiscoveryScreen()),
            ),
            _item(
              Icons.map,
              green,
              l10n.menu_map,
              l10n.menu_mapSub,
              () => switchMainTab(context, mainTabMap, from: mainTabMenu),
            ),
            _header(l10n.menu_repeater),
            _item(
              Icons.cell_tower,
              orange,
              l10n.menu_setup,
              l10n.menu_setupSub,
              on ? () => _setUpRepeater(connector) : null,
            ),
            _header(l10n.menu_myRadio),
            _item(
              Icons.badge,
              purple,
              l10n.menu_name,
              l10n.menu_nameSub,
              on ? () => _open(const NodeNameScreen()) : null,
            ),
            _item(
              Icons.public,
              purple,
              l10n.menu_radio,
              l10n.menu_radioSub,
              on
                  ? () => _open(RadioSettingsScreen(connector: connector))
                  : null,
            ),
            _item(
              Icons.my_location,
              purple,
              l10n.quick_setLocation,
              l10n.menu_locationSub,
              on
                  ? () => QuickActions(
                      connector: connector,
                    ).setLocation(context)
                  : null,
            ),
            _item(
              Icons.battery_full,
              purple,
              l10n.menu_info,
              l10n.menu_infoSub,
              on ? () => _open(const DeviceInfoScreen()) : null,
            ),
            _item(
              Icons.tune,
              purple,
              l10n.menu_allSettings,
              l10n.menu_allSettingsSub,
              () => _open(const SettingsScreen()),
            ),
            _header(l10n.menu_app),
            _item(
              Icons.translate,
              slate,
              l10n.menu_appSettings,
              l10n.menu_appSettingsSub,
              () => _open(const AppSettingsScreen()),
            ),
            _item(
              Icons.help_outline,
              slate,
              l10n.menu_help,
              l10n.menu_helpSub,
              _help,
            ),
            const Center(child: UpdateButton()),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: QuickSwitchBar(
            selectedIndex: mainTabMenu,
            onDestinationSelected: (index) =>
                switchMainTab(context, index, from: mainTabMenu),
            chatsUnreadCount: connector.getTotalUnreadCount(),
          ),
        ),
      ),
    );
  }
}
