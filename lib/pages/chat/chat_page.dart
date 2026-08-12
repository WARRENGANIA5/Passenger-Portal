import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/chat_message.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/trip_service.dart';
import '../../services/vehicle_service.dart';
import '../../theme/app_theme.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final uid = context.read<AuthService>().currentUser?.id;
    if (uid == null) return;
    setState(() => _sending = true);
    try {
      await context.read<ChatService>().send(senderUid: uid, text: text);
      _controller.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final trip = context.watch<TripService>().nextUpcomingTrip;
    final driverName = context.watch<VehicleService>().vehicle.driverName;
    final chatService = context.watch<ChatService>();
    final messages = chatService.messages;
    final myUid = context.watch<AuthService>().currentUser?.id;

    // Marks the driver's messages seen now that the passenger is actually
    // looking at this thread (harmless/no-op if there's nothing unseen —
    // see ChatService.markSeen).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (myUid != null) chatService.markSeen(myUid);
    });

    final title = trip == null
        ? 'Chat'
        : (trip.assignedDriverName.isNotEmpty ? trip.assignedDriverName : driverName);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: trip == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'You have no confirmed trip to chat about yet.',
                  style: TextStyle(color: AppColors.textMuted),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: messages.isEmpty
                      ? const Center(
                          child: Text('No messages yet — say hello!', style: TextStyle(color: AppColors.textMuted)),
                        )
                      : ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.all(16),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final message = messages.reversed.toList()[index];
                            final isMine = message.senderUid == myUid;
                            return _ChatBubble(
                              message: message,
                              isMine: isMine,
                              onUnsend: isMine ? () => chatService.delete(message.id) : null,
                              onHide: () => chatService.hideForMe(message.id),
                            );
                          },
                        ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(),
                            decoration: const InputDecoration(hintText: 'Type a message…'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _sending ? null : _send,
                          icon: const Icon(Icons.send),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, required this.isMine, this.onUnsend, required this.onHide});
  final ChatMessage message;
  final bool isMine;
  final VoidCallback? onUnsend;
  final VoidCallback onHide;

  Future<void> _showActions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility_off_outlined),
              title: const Text('Delete for me'),
              subtitle: const Text('Only removes it from your view.'),
              onTap: () => Navigator.pop(context, 'hide'),
            ),
            if (onUnsend != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.danger),
                title: const Text('Unsend for everyone'),
                subtitle: const Text('Removes it for both of you.'),
                onTap: () => Navigator.pop(context, 'unsend'),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'hide') {
      onHide();
    } else if (action == 'unsend') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Unsend message?'),
          content: const Text('This removes it for both of you. This cannot be undone.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Unsend')),
          ],
        ),
      );
      if (confirmed == true) onUnsend?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => _showActions(context),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.7),
          decoration: BoxDecoration(
            color: isMine ? AppColors.primary : AppColors.bg,
            border: isMine ? null : Border.all(color: AppColors.border),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(isMine ? 14 : 2),
              bottomRight: Radius.circular(isMine ? 2 : 14),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.text,
                style: TextStyle(color: isMine ? Colors.white : AppColors.text, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    DateFormat('h:mm a').format(message.sentAt),
                    style: TextStyle(
                      color: isMine ? Colors.white70 : AppColors.textMuted,
                      fontSize: 10.5,
                    ),
                  ),
                  // Read receipt — only shown on the passenger's own
                  // messages, mirroring the sent/seen convention of
                  // consumer chat apps.
                  if (isMine) ...[
                    const SizedBox(width: 4),
                    Icon(
                      message.seen ? Icons.done_all : Icons.done,
                      size: 13,
                      color: message.seen ? const Color(0xFF7EC8FF) : Colors.white70,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
