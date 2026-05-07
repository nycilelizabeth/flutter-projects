import 'package:flutter/material.dart';
import '../theme/colors.dart';

class BBLFAppBar extends StatelessWidget implements PreferredSizeWidget {
  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: BBLFColors.primaryDarkBlue,
      leading: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, color: BBLFColors.white),
        onSelected: (value) {
          // Handle menu actions
        },
        itemBuilder: (context) => [
          const PopupMenuItem(value: 'Settings', child: Text('Settings')),
          const PopupMenuItem(value: 'Help', child: Text('Help')),
        ],
      ),
      title: const Text(
        'BBLF',
        style: TextStyle(
          color: BBLFColors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.account_circle, color: BBLFColors.white),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.notifications, color: BBLFColors.white),
          onPressed: () {},
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
