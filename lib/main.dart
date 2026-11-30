import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'data/voz_models.dart';
import 'data/voz_web_repository.dart';

import 'screens/alerts_page.dart';
import 'screens/compose_page.dart';
import 'screens/forum_page.dart';
import 'screens/history_page.dart';
import 'screens/home_page.dart';
import 'screens/inbox_page.dart';
import 'screens/login_page.dart';
import 'screens/manage_pins_page.dart';
import 'screens/settings_page.dart';
import 'screens/thread_page.dart';
import 'theme/voz_theme.dart';

void main() => runApp(const VozClientApp());

const _pageLight = Color(0xFFF4F3F7);

class VozClientApp extends StatefulWidget {
  const VozClientApp({super.key});

  @override
  State<VozClientApp> createState() => _VozClientAppState();
}

class _VozClientAppState extends State<VozClientApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final VozWebRepository _repository = VozWebRepository();
  ThemeMode _themeMode = ThemeMode.system;
  bool _signedIn = false;
  bool _loadingForums = true;
  String? _forumError;
  List<VozForum> _forums = [];
  int _selectedTab = 0;
  final Set<String> _pinned = {'33', '17'};
  final List<VozThread> _readHistory = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadForums();
    });
  }

  Future<void> _loadForums() async {
    setState(() {
      _loadingForums = true;
      _forumError = null;
    });
    try {
      final forums = await _repository.fetchForums();
      if (!mounted) return;
      setState(() {
        _forums = forums;
        _loadingForums = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _forumError = error.toString();
        _loadingForums = false;
      });
    }
  }

  void _open(Widget page) => _navigatorKey.currentState
      ?.push<void>(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final light = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
          seedColor: vozBlue, brightness: Brightness.light),
      scaffoldBackgroundColor: _pageLight,
      appBarTheme: const AppBarTheme(
          backgroundColor: vozBlue,
          foregroundColor: Colors.white,
          centerTitle: true),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: vozBlue.withOpacity(.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 11,
            color: states.contains(WidgetState.selected)
                ? vozBlue
                : Colors.black54)),
      ),
    );
    final dark = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme:
          ColorScheme.fromSeed(seedColor: vozBlue, brightness: Brightness.dark),
      appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF101113),
          foregroundColor: Colors.white,
          centerTitle: true),
      navigationBarTheme:
          const NavigationBarThemeData(backgroundColor: Color(0xFF17181A)),
    );
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'vozForums',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: _themeMode,
      home: _buildShell(),
    );
  }

  Widget _buildShell() => Scaffold(
        drawer: _buildDrawer(),
        appBar: AppBar(
          leading: Builder(
              builder: (context) => IconButton(
                  icon: const Icon(Icons.menu),
                  onPressed: () => Scaffold.of(context).openDrawer())),
          title: Text(
              const [
                'vozForums',
                'Điểm Báo',
                'Chuyện trò linh tinh™',
                'Cài đặt'
              ][_selectedTab],
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          actions: [
            IconButton(
                tooltip: 'Thông báo',
                onPressed: () => _open(AlertsPage(repository: _repository)),
                icon: const Icon(Icons.notifications_none)),
          ],
        ),
        body: Stack(children: [
          Positioned.fill(
              child: IndexedStack(index: _selectedTab, children: [
            HomePage(
                forums: _forums,
                pinned: _pinned,
                isLoading: _loadingForums,
                error: _forumError,
                onRetry: _loadForums,
                onTogglePin: _togglePin,
                onForum: _openForum,
                onManagePins: _managePins),
            _findForum('Điểm báo') == null
                ? const Center(child: Text('Đang tải forum Điểm báo…'))
                : ForumPage(
                    forum: _findForum('Điểm báo')!,
                    repository: _repository,
                    onOpenThread: _openThread,
                    onCompose: () => _compose(forum: _findForum('Điểm báo')),
                    embedded: true),
            _findForum('Chuyện trò linh tinh™') == null
                ? const Center(
                    child: Text('Đang tải forum Trò chuyện linh tinh…'))
                : ForumPage(
                    forum: _findForum('Chuyện trò linh tinh™')!,
                    repository: _repository,
                    onOpenThread: _openThread,
                    onCompose: () =>
                        _compose(forum: _findForum('Chuyện trò linh tinh™')),
                    embedded: true),
            SettingsPage(
                themeMode: _themeMode,
                onThemeChanged: (value) => setState(() => _themeMode = value),
                signedIn: _signedIn,
                onLogin: _showLogin),
          ])),
          Positioned(
              right: 0,
              bottom: 0,
              child: SizedBox(
                  width: 1,
                  height: 1,
                  child: ExcludeSemantics(
                      child: IgnorePointer(
                          child: Opacity(
                              opacity: 0.01,
                              child: WebViewWidget(
                                  controller:
                                      _repository.webViewController))))))
        ]),
        floatingActionButton: _selectedTab < 3
            ? FloatingActionButton(
                onPressed: () => _compose(
                    forum: _selectedTab == 1
                        ? _findForum('Điểm báo')
                        : _selectedTab == 2
                            ? _findForum('Chuyện trò linh tinh™')
                            : null),
                backgroundColor: vozBlue,
                foregroundColor: Colors.white,
                child: const Icon(Icons.edit))
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedTab,
          onDestinationSelected: (index) =>
              setState(() => _selectedTab = index),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'vozForums'),
            NavigationDestination(icon: Icon(Icons.public), label: 'Điểm Báo'),
            NavigationDestination(
                icon: Icon(Icons.forum_outlined),
                selectedIcon: Icon(Icons.forum),
                label: 'Trò chuyện'),
            NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Cài đặt'),
          ],
        ),
      );

  Widget _buildDrawer() => Drawer(
        child: SafeArea(
          child: Column(children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
              color: const Color(0xFF123950),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                        backgroundColor: Colors.white24,
                        child: Icon(
                            _signedIn ? Icons.person : Icons.person_outline,
                            color: Colors.white)),
                    const SizedBox(height: 12),
                    Text(_signedIn ? 'voz_member' : 'Khách',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text(
                        _signedIn
                            ? 'Thành viên VOZ'
                            : 'Đăng nhập để đồng bộ tài khoản',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  ]),
            ),
            _drawerItem(Icons.home_outlined, 'Trang chủ', () => _closeDrawer()),
            _drawerItem(Icons.forum_outlined, 'Diễn đàn', () {
              _closeDrawer();
              setState(() => _selectedTab = 0);
            }),
            _drawerItem(Icons.notifications_none, 'Thông báo', () {
              _closeDrawer();
              _open(AlertsPage(repository: _repository));
            }),
            _drawerItem(Icons.mail_outline, 'Hộp thư', () {
              _closeDrawer();
              _open(InboxPage(repository: _repository));
            }),
            _drawerItem(Icons.history, 'Lịch sử đọc', () {
              _closeDrawer();
              _open(HistoryPage(
                  threads: _readHistory, onOpenThread: _openThread));
            }),
            const Divider(),
            _drawerItem(_signedIn ? Icons.logout : Icons.login,
                _signedIn ? 'Đăng xuất' : 'Đăng nhập', () {
              _closeDrawer();
              if (_signedIn) {
                _repository.logout();
                setState(() => _signedIn = false);
              } else {
                _showLogin();
              }
            }),
          ]),
        ),
      );

  Widget _drawerItem(IconData icon, String title, VoidCallback onTap) =>
      ListTile(
          leading: Icon(icon), title: Text(title), dense: true, onTap: onTap);
  void _closeDrawer() => _navigatorKey.currentState?.pop();

  VozForum? _findForum(String name) {
    for (final forum in _forums) {
      if (forum.name.toLowerCase().contains(name.toLowerCase())) return forum;
    }
    return null;
  }

  void _togglePin(VozForum forum) {
    if (_isFixedForum(forum)) return;
    setState(() {
      if (!_pinned.remove(forum.id)) _pinned.add(forum.id);
    });
  }

  bool _isFixedForum(VozForum forum) =>
      forum.name.toLowerCase().contains('điểm báo') ||
      forum.name.toLowerCase().contains('chuyện trò linh tinh');

  void _openForum(VozForum forum) => _open(ForumPage(
      forum: forum,
      repository: _repository,
      onOpenThread: _openThread,
      onCompose: () => _compose(forum: forum)));

  void _openThread(VozThread thread) {
    setState(() {
      _readHistory.removeWhere((item) => item.url == thread.url);
      _readHistory.insert(0, thread);
    });
    _open(ThreadPage(
        repository: _repository, thread: thread, onLogin: _showLogin));
  }

  void _compose({VozForum? forum}) {
    if (!_signedIn) {
      _showLogin(message: 'Đăng nhập để tạo chủ đề hoặc trả lời.');
      return;
    }
    final targetForum = forum ?? _findForum('Chuyện trò linh tinh™');
    if (targetForum == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không tìm thấy forum để đăng bài.')));
      return;
    }
    _open(ComposePage(
        forum: targetForum,
        onSubmit: (title, body) => _repository.createThread(targetForum.url,
            title: title, message: body)));
  }

  void _showLogin({String? message}) => _open(LoginPage(
        message: message,
        onAuthenticated: () {
          _repository.markSessionAuthenticated();
          if (mounted) setState(() => _signedIn = true);
        },
      ));

  void _managePins() => _open(ManagePinsPage(
      forums: _forums,
      pinned: _pinned,
      onToggle: (forum) => setState(() => _togglePin(forum))));
}
