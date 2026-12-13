// lib/screens/circle_chat_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/circle_message_service.dart';
import '../theme/app_colors.dart';

class CircleChatScreen extends StatefulWidget {
  const CircleChatScreen({
    super.key,
    required this.circleId,
    required this.circleName,
  });

  final String circleId;
  final String circleName;

  @override
  State<CircleChatScreen> createState() => _CircleChatScreenState();
}

class _CircleChatScreenState extends State<CircleChatScreen> {
  final CircleMessageService _messageService = CircleMessageService();
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isSending = false;
  final Map<String, String> _senders = <String, String>{};

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final String content = _messageController.text.trim();
    if (content.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    try {
      await _messageService.sendTextMessage(
        circleId: widget.circleId,
        content: content,
      );
      _messageController.clear();
      _scrollToBottom();
    } catch (error) {
      if (mounted) _showMessage(_readableError(error));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<String> _loadSender(String userId) async {
    final String? cached = _senders[userId];
    if (cached != null) return cached;

    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await _firestore.collection('users').doc(userId).get();
      final String username =
          (snapshot.data()?['username'] as String? ?? 'Reader').trim();
      _senders[userId] = username;
      return username;
    } catch (_) {
      _senders[userId] = 'Reader';
      return 'Reader';
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  String _readableError(Object error) {
    final String message = error.toString();
    if (message.contains('permission-denied')) {
      return 'Only circle members can use this group chat.';
    }
    if (message.startsWith('Bad state: ')) {
      return message.replaceFirst('Bad state: ', '');
    }
    if (message.startsWith('Invalid argument(s): ')) {
      return message.replaceFirst('Invalid argument(s): ', '');
    }
    return 'Unable to complete the chat operation.';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final String? currentUserId = _firebaseAuth.currentUser?.uid;

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(title: Text(widget.circleName)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _messageService.watchMessages(widget.circleId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    final String error = snapshot.error.toString();
                    return _ChatError(
                      message: error.contains('failed-precondition')
                          ? 'Firestore needs an index for this chat. Open the link in the debug console to create it.'
                          : 'Unable to load the group chat.',
                    );
                  }

                  final List<Map<String, dynamic>> messages =
                      snapshot.data ?? <Map<String, dynamic>>[];
                  if (messages.isEmpty) return const _EmptyChat();

                  _scrollToBottom();
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final bool isWide =
                          constraints.maxWidth > constraints.maxHeight;
                      final double horizontalPadding =
                          constraints.maxWidth * (isWide ? 0.16 : 0.04);

                      return ListView.builder(
                        controller: _scrollController,
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          constraints.maxHeight * 0.025,
                          horizontalPadding,
                          constraints.maxHeight * 0.04,
                        ),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final Map<String, dynamic> message = messages[index];
                          final bool isOwn =
                              message['senderId'] == currentUserId;

                          return FutureBuilder<String>(
                            future: _loadSender(message['senderId'] as String),
                            builder: (context, senderSnapshot) {
                              final String senderName =
                                  senderSnapshot.data ?? 'Reader';

                              return _TextMessageBubble(
                                senderName: senderName,
                                content: (message['content'] as String? ?? '').trim(),
                                sentAt: (message['sentAt'] as Timestamp?)?.toDate(),
                                isOwn: isOwn,
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            _MessageComposer(
              controller: _messageController,
              isSending: _isSending,
              onSend: _sendMessage,
            ),
          ],
        ),
      ),
    );
  }
}

class _TextMessageBubble extends StatelessWidget {
  const _TextMessageBubble({
    required this.senderName,
    required this.content,
    required this.sentAt,
    required this.isOwn,
  });

  final String senderName;
  final String content;
  final DateTime? sentAt;
  final bool isOwn;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isOwn ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.76,
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: isOwn ? AppColors.forest : AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: isOwn ? null : Border.all(color: AppColors.inputBorder),
          ),
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isOwn) ...[
                  Text(
                    senderName,
                    style: const TextStyle(
                      color: AppColors.forest,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 5),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    content,
                    style: TextStyle(
                      color: isOwn ? AppColors.white : AppColors.charcoal,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    _formatTime(sentAt),
                    style: TextStyle(
                      color: isOwn
                          ? AppColors.white.withValues(alpha: 0.7)
                          : AppColors.secondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.inputBorder),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: !isSending,
              minLines: 1,
              maxLines: 5,
              maxLength: 2000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Write to the circle...',
                counterText: '',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) {
                if (!isSending) onSend();
              },
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filled(
            onPressed: isSending ? null : onSend,
            tooltip: 'Send message',
            icon: isSending
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'No messages yet. Start the group discussion.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.secondary),
        ),
      ),
    );
  }
}

class _ChatError extends StatelessWidget {
  const _ChatError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.error),
        ),
      ),
    );
  }
}

String _formatTime(DateTime? dateTime) {
  if (dateTime == null) return 'Sending...';
  final DateTime localDate = dateTime.toLocal();
  final String hour = localDate.hour.toString().padLeft(2, '0');
  final String minute = localDate.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}