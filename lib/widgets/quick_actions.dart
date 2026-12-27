import 'package:flutter/material.dart';

import '../connector/meshcore_connector.dart';
import '../helpers/phone_location.dart';
import '../l10n/l10n.dart';
import '../screens/channel_chat_screen.dart';
import '../utils/app_logger.dart';
import '../utils/main_navigation.dart';
import 'quick_switch_bar.dart';
import 'update_button.dart';

/// The big buttons at the top of Chats.
class QuickActions extends StatelessWidget {
  final MeshCoreConnector connector;

  const QuickActions({super.key, required this.connector});

  Future<void> _findRadio(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final sent = context.l10n.quick_findRadioSent;
    final failed = context.l10n.contacts_advertFailed;
    try {
      await connector.sendSelfAdvert(flood: false);
      messenger.showSnackBar(SnackBar(content: Text(sent)));
    } catch (e) {
      appLogger.error('Self advert failed: $e', tag: 'QuickActions');
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  Future<void> _setLocation(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(l10n.quick_locationConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.common_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.common_ok),
          ),
        ],
      ),
    );
    if (agreed != true) return;
    final position = await phoneLocation();
    if (position == null || !connector.isConnected) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.quick_locationFailed)),
      );
      return;
    }
    await connector.setNodeLocation(
      lat: position.latitude,
      lon: position.longitude,
    );
    await connector.refreshDeviceInfo();
    messenger.showSnackBar(SnackBar(content: Text(l10n.quick_locationSet)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final matches = connector.channels.where((c) => c.isPublicChannel);
    final publicChannel = matches.isEmpty ? null : matches.first;
    const big = Size.fromHeight(56);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: big),
            onPressed: () => _findRadio(context),
            icon: const Icon(Icons.cell_tower),
            label: Text(l10n.quick_findRadio),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: big),
                  onPressed: publicChannel == null
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                ChannelChatScreen(channel: publicChannel),
                          ),
                        ),
                  icon: const Icon(Icons.groups),
                  label: Text(l10n.quick_group),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: big),
                  onPressed: () => switchMainTab(
                    context,
                    mainTabContacts,
                    from: mainTabChats,
                  ),
                  icon: const Icon(Icons.person),
                  label: Text(l10n.quick_private),
                ),
              ),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => _setLocation(context),
                icon: const Icon(Icons.my_location),
                label: Text(l10n.quick_setLocation),
              ),
              const UpdateButton(),
            ],
          ),
        ],
      ),
    );
  }
}
