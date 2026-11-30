import 'package:flutter/material.dart';
import '../data/voz_models.dart';
import '../data/voz_web_repository.dart';
import '../theme/voz_theme.dart';
import '../widgets/forum_widgets.dart';

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key, required this.repository});
  final VozWebRepository repository;
  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  List<VozAlert> _alerts = [];
  String? _error;
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final alerts = await widget.repository.fetchAlerts();
      if (mounted) {
        setState(() {
          _alerts = alerts;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar:
          AppBar(leading: const BackButton(), title: const Text('Thông báo')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorPanel(message: _error!, onRetry: _load)
              : _alerts.isEmpty
                  ? const Center(child: Text('Chưa có thông báo'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                          itemCount: _alerts.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final alert = _alerts[index];
                            return ListTile(
                                leading: const CircleAvatar(
                                    backgroundColor: Color(0x1F5D72AD),
                                    child: Icon(Icons.notifications_none,
                                        color: vozBlue)),
                                title: Text(alert.title),
                                subtitle: Text('${alert.body}\n${alert.time}',
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis));
                          })));
}
