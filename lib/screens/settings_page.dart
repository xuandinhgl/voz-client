import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage(
      {super.key,
      required this.themeMode,
      required this.onThemeChanged,
      required this.signedIn,
      required this.onLogin});
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final bool signedIn;
  final VoidCallback onLogin;
  @override
  Widget build(BuildContext context) => Scaffold(
          body: ListView(padding: const EdgeInsets.all(12), children: [
        Card(
            child: Column(children: [
          ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(signedIn ? 'voz_member' : 'Tài khoản'),
              subtitle: Text(signedIn
                  ? 'Đã đăng nhập'
                  : 'Đăng nhập để sử dụng đầy đủ tính năng'),
              trailing: const Icon(Icons.chevron_right),
              onTap: onLogin),
          const Divider(height: 1),
          ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Giao diện'),
              subtitle: Text(themeMode == ThemeMode.system
                  ? 'Theo hệ thống'
                  : themeMode == ThemeMode.dark
                      ? 'Tối'
                      : 'Sáng'),
              trailing: DropdownButton<ThemeMode>(
                  value: themeMode,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(
                        value: ThemeMode.system, child: Text('Tự động')),
                    DropdownMenuItem(
                        value: ThemeMode.light, child: Text('Sáng')),
                    DropdownMenuItem(value: ThemeMode.dark, child: Text('Tối'))
                  ],
                  onChanged: (value) {
                    if (value != null) onThemeChanged(value);
                  }))
        ])),
        const SizedBox(height: 8),
        const Card(
            child: ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Về ứng dụng'),
                subtitle: Text('VOZ client · Bản giao diện mẫu'))),
      ]));
}
