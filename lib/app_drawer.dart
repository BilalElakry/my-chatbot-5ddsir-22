import 'package:flutter/material.dart';

class AppDrawer extends StatelessWidget {
  final VoidCallback? onClearConversation;
  final VoidCallback? onLogout;

  const AppDrawer({
    super.key,
    this.onClearConversation,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.inversePrimary,
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.deepPurple,
                  child: Icon(Icons.smart_toy, color: Colors.white, size: 30),
                ),
                SizedBox(height: 12),
                Text(
                  'Assistant Vocal',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Powered by Gemini',
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.chat_bubble_outline),
            title: const Text('Chat'),
            onTap: () {
              Navigator.pop(context); // Closes the drawer
            },
          ),
          if (onClearConversation != null)
            ListTile(
              leading: const Icon(Icons.delete_sweep_outlined),
              title: const Text('Clear Conversation'),
              onTap: () {
                Navigator.pop(context);
                onClearConversation!();
              },
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.login),
            title: const Text('Login Screen'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
          ListTile(
            leading: const Icon(Icons.person_add_outlined),
            title: const Text('Register Screen'),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, '/register');
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              'Logout',
              style: TextStyle(color: Colors.redAccent),
            ),
            onTap: () {
              Navigator.pop(context);
              if (onLogout != null) {
                onLogout!();
              } else {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
    );
  }
}