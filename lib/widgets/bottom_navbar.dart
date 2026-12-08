import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BottomNavbar extends StatelessWidget {
  const BottomNavbar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  static const List<NavigationItem> _items = [
    NavigationItem(label: 'Home', icon: Icons.home_outlined, activeIcon: Icons.home),
    NavigationItem(label: 'My Library', icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book),
    NavigationItem(label: 'Discover', icon: Icons.explore_outlined, activeIcon: Icons.explore),
    NavigationItem(label: 'Community', icon: Icons.people_outline, activeIcon: Icons.people),
    NavigationItem(label: 'Profile', icon: Icons.person_outline, activeIcon: Icons.person),
  ];

  static const Color _activeColor = Color(0xFF36834B);
  static const Color _inactiveColor = Color(0xFF888888);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFFFEFA),
          border: Border(top: BorderSide(color: Color(0xFFE5E5E5), width: 0.8)),
        ),
        child: Row(
          children: List.generate(_items.length, (index) {
            final NavigationItem item = _items[index];
            final bool isSelected = selectedIndex == index;
            final Color color = isSelected ? _activeColor : _inactiveColor;

            Widget icon = Icon(
              isSelected ? item.activeIcon : item.icon,
              color: color,
              size: 24,
            );

            if (index == 4) {
              icon = _ProfileIconWithBadge(child: icon);
            }

            return Expanded(
              child: InkWell(
                onTap: () => onItemSelected(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      icon,
                      const SizedBox(height: 4),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _ProfileIconWithBadge extends StatelessWidget {
  const _ProfileIconWithBadge({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return child;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('messages')
          .where('receiverId', isEqualTo: user.uid)
          .where('isRead', isEqualTo: false)
          .snapshots(),
      builder: (context, messagesSnapshot) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('book_requests')
              .where('userId', isEqualTo: user.uid)
              .snapshots(),
          builder: (context, requestsSnapshot) {
            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('reviews')
                  .where('userId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, reviewsSnapshot) {
                return StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('review_comments')
                      .snapshots(),
                  builder: (context, commentsSnapshot) {
                    // 1. Üzenetek
                    final int unreadMsgs = messagesSnapshot.data?.docs.length ?? 0;

                    // 2. Kérések
                    final int unseenRequests = requestsSnapshot.data?.docs.where((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final reviewed = data['reviewedAt'] as Timestamp?;
                          final seen = data['seenByUserAt'] as Timestamp?;
                          if (reviewed == null) return false;
                          if (seen == null) return true;
                          return seen.compareTo(reviewed) < 0;
                        }).length ??
                        0;

                    // 3. Review kommentek
                    int unseenReviewComments = 0;
                    if (reviewsSnapshot.data != null && commentsSnapshot.data != null) {
                      final myReviewIds = reviewsSnapshot.data!.docs.map((d) => d.id).toSet();
                      
                      unseenReviewComments = commentsSnapshot.data!.docs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final reviewId = data['reviewId'] as String?;
                        final commentUserId = data['userId'] as String?;
                        final seenAt = data['seenByReviewOwnerAt'];

                        // A saját review-mhoz tartozik, NEM én írtam, és még nem láttam (seenByReviewOwnerAt null)
                        return myReviewIds.contains(reviewId) && 
                               commentUserId != user.uid && 
                               seenAt == null;
                      }).length;
                    }

                    final int totalCount = unreadMsgs + unseenRequests + unseenReviewComments;

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        child,
                        if (totalCount > 0)
                          Positioned(
                            top: -4,
                            right: -4,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class NavigationItem {
  const NavigationItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}