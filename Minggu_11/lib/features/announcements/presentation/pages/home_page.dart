import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/errors/api_errors.dart';
import '../../../../routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/data/datasources/push_datasource.dart';
import '../../../notifications/presentation/providers/push_provider.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _subscribed = true;
  String? _apiMessage;

  Future<void> _toggleTopic(bool value) async {
    try {
      value ? await subscribeTopic() : await unsubscribeTopic();
      setState(() => _subscribed = value);
    } catch (e) {
      _snack('Gagal ubah langganan: ${friendlyErrorMessage(e)}');
    }
  }

  Future<void> _callApi() async {
    setState(() => _apiMessage = 'Memanggil API...');
    try {
      await ref.read(apiClientProvider).get('/announcements');
      setState(() => _apiMessage = 'Berhasil');
    } catch (e) {
      // UI hanya menerima pesan ramah, bukan exception mentah.
      setState(() => _apiMessage = friendlyErrorMessage(e));
    }
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final push = ref.watch(pushSetupProvider);
    final ready = push.value == PushStatus.ready;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengumuman Kampus'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authStateProvider.notifier).logout(),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        itemBuilder: (context, index) {
          if (index < 3) {
            final id = '${index + 1}';
            return AnnouncementCard(id: id);
          }
          if (index == 3) {
            return const SizedBox(height: 16);
          }
          if (index == 4) {
            return Text(
              'Debug',
              style: Theme.of(context).textTheme.titleMedium,
            );
          }
          return DebugCard(
            push: push,
            ready: ready,
            subscribed: _subscribed,
            apiMessage: _apiMessage,
            onToggleTopic: _toggleTopic,
            onCallApi: _callApi,
            onRepeatSetup: () => ref.invalidate(pushSetupProvider),
          );
        },
      ),
    );
  }
}

class AnnouncementCard extends StatelessWidget {
  const AnnouncementCard({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.campaign_outlined),
        title: Text('Pengumuman #$id'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(Routes.announcementOf(id)),
      ),
    );
  }
}

class DebugCard extends StatelessWidget {
  const DebugCard({
    super.key,
    required this.push,
    required this.ready,
    required this.subscribed,
    required this.apiMessage,
    required this.onToggleTopic,
    required this.onCallApi,
    required this.onRepeatSetup,
  });

  final AsyncValue<PushStatus> push;
  final bool ready;
  final bool subscribed;
  final String? apiMessage;
  final ValueChanged<bool> onToggleTopic;
  final VoidCallback onCallApi;
  final VoidCallback onRepeatSetup;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status FCM: ${push.when(data: (status) => switch (status) {
                PushStatus.ready => 'siap',
                PushStatus.permissionDenied => 'izin notifikasi ditolak',
                PushStatus.firebaseNotConfigured => 'Firebase belum dikonfigurasi',
              }, loading: () => 'menyiapkan...', error: (error, _) => 'gagal: ${friendlyErrorMessage(error)}')}',
            ),
            const SizedBox(height: 4),
            ValueListenableBuilder<String?>(
              valueListenable: latestFcmToken,
              builder: (_, token, _) => Text('FCM token: ${maskToken(token)}'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Topik $topicPengumuman'),
              value: subscribed,
              onChanged: ready ? onToggleTopic : null,
            ),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  onPressed: onRepeatSetup,
                  child: const Text('Ulangi setup FCM'),
                ),
                OutlinedButton(
                  onPressed: onCallApi,
                  child: const Text('Tes API (401/offline)'),
                ),
              ],
            ),
            if (apiMessage != null) ...[
              const SizedBox(height: 4),
              Text('API: $apiMessage'),
            ],
          ],
        ),
      ),
    );
  }
}
