import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.onAuthenticated,
    this.message,
  });

  final VoidCallback onAuthenticated;
  final String? message;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final WebViewController _controller = WebViewController();
  bool _loading = true;
  bool _completed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadLoginPage();
  }

  Future<void> _loadLoginPage() async {
    try {
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _loading = false);
          _checkVisibleSession();
        },
      ));
      await _controller.loadRequest(Uri.https('voz.vn', '/login/'));
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Không tải được trang đăng nhập VOZ: $error';
        });
      }
    }
  }

  Future<void> _checkVisibleSession() async {
    if (_completed) return;
    try {
      final result = await _controller.runJavaScriptReturningResult(
          'Boolean(document.querySelector(\'a[href*="/logout"], .p-navgroup-link--user, a[data-xf-click="menu"][href*="/account/"]\'))');
      if (result == true || result.toString() == 'true') {
        _acceptSession();
      }
    } catch (_) {
      // The page can still be loading its scripts; the manual check remains available.
    }
  }

  void _acceptSession() {
    if (_completed) return;
    _completed = true;
    widget.onAuthenticated();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: const Text('Đăng nhập VOZ'),
        ),
        body: Column(children: [
          if (widget.message != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: Text(widget.message!),
            ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(child: WebViewWidget(controller: _controller)),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _acceptSession,
                  icon: const Icon(Icons.verified_user_outlined),
                  label: const Text('Đã đăng nhập — tiếp tục'),
                ),
              ),
            ),
          ),
        ]),
      );
}
