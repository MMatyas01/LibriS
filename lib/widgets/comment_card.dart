// lib/widgets/comment_card.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/app_colors.dart';
import '../widgets/user_avatar.dart'; // ÚJ IMPORT a profilképhez

class CommentCard extends StatelessWidget {
  final String commentId;
  final Map<String, dynamic> comment;
  final bool showActions; // Ha igaz, megjelenik a kebab menü (ha a user a tulajdonos)

  const CommentCard({
    super.key,
    required this.commentId,
    required this.comment,
    this.showActions = false,
  });

  Future<void> _editComment(BuildContext context, String currentText) async {
    final textController = TextEditingController(text: currentText);

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Comment'),
          content: TextField(
            controller: textController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Your comment',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (result == true && textController.text.trim().isNotEmpty) {
      await FirebaseFirestore.instance.collection('review_comments').doc(commentId).update({
        'text': textController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _deleteComment(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Comment'),
        content: const Text('Are you sure you want to delete this comment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseFirestore.instance.collection('review_comments').doc(commentId).delete();
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'[\s._-]+')).where((part) => part.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    if (parts.isNotEmpty && parts.first.length >= 2) {
      return parts.first.substring(0, 2).toUpperCase();
    }
    return parts.isNotEmpty ? parts.first[0].toUpperCase() : 'AR';
  }

  @override
  Widget build(BuildContext context) {
    final commentUserId = comment['userId'] ?? '';
    final commentText = comment['text'] ?? '';
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(commentUserId).get(),
      builder: (context, commentUserSnapshot) {
        String commentUserName = 'Anonymous';
        String? profileImageBase64;

        if (commentUserSnapshot.hasData && commentUserSnapshot.data!.exists && !commentUserSnapshot.hasError) {
          final userData = commentUserSnapshot.data!.data() as Map<String, dynamic>;
          if (userData['accountVisibility'] == 'public' || commentUserId == currentUserId) {
            commentUserName = userData['username'] ?? userData['email']?.split('@').first ?? 'Reader';
            profileImageBase64 = userData['profileImage'] as String?; // Base64 string
          }
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // ÚJ: Profilkép megjelenítése
                  UserAvatar(
                    initials: _getInitials(commentUserName),
                    radius: 14,
                    imageUrl: profileImageBase64,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      commentUserName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                  // Kebab menü, ha a showActions igaz és a user a tulajdonos
                  if (showActions && currentUserId == commentUserId)
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.more_vert, size: 18, color: Colors.grey),
                      onSelected: (value) async {
                        if (value == 'edit') {
                          await _editComment(context, commentText);
                        } else if (value == 'delete') {
                          await _deleteComment(context);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(commentText, style: const TextStyle(fontSize: 14, color: AppColors.charcoal)),
            ],
          ),
        );
      },
    );
  }
}