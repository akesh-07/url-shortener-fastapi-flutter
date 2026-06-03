import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_repository.dart';
import 'shortener_controller.dart';

class ShortenerPage extends ConsumerStatefulWidget {
  const ShortenerPage({super.key});

  @override
  ConsumerState<ShortenerPage> createState() => _ShortenerPageState();
}

class _ShortenerPageState extends ConsumerState<ShortenerPage> {
  final _urlController = TextEditingController();
  String? _historyLoadedForUid;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    ref.invalidate(shortenerControllerProvider);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shortenerControllerProvider);
    final notifier = ref.read(shortenerControllerProvider.notifier);
    final user = ref.watch(authStateProvider).value;
    final messenger = ScaffoldMessenger.of(context);

    if (user != null &&
        _historyLoadedForUid != user.uid &&
        !state.isFetchingLinks) {
      _historyLoadedForUid = user.uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifier.fetchLinks();
      });
    }
    if (user == null && _historyLoadedForUid != null) {
      _historyLoadedForUid = null;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('URL Shortener'),
        actions: [
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Text(
                  user.email ?? user.uid,
                  style: Theme.of(context).textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          TextButton(
            onPressed: _signOut,
            child: const Text('Sign Out'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'Long URL',
                hintText: 'https://example.com/very/long/url',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: state.isLoading
                  ? null
                  : () {
                      notifier.createShortUrl(
                        longUrl: _urlController.text.trim(),
                      );
                    },
              child: state.isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Generate Short URL'),
            ),
            const SizedBox(height: 20),
            if (state.shortUrl != null)
              Row(
                children: [
                  Expanded(
                    child: SelectableText('Short URL: ${state.shortUrl}'),
                  ),
                  IconButton(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: state.shortUrl!),
                      );
                      messenger.showSnackBar(
                        const SnackBar(content: Text('Short URL copied')),
                      );
                    },
                    icon: const Icon(Icons.copy),
                    tooltip: 'Copy short URL',
                  ),
                ],
              ),
            if (state.error != null)
              Text(
                state.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Your Links',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                IconButton(
                  onPressed: state.isFetchingLinks
                      ? null
                      : () => notifier.fetchLinks(),
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh history',
                ),
              ],
            ),
            Expanded(
              child: state.isFetchingLinks
                  ? const Center(child: CircularProgressIndicator())
                  : state.links.isEmpty
                      ? const Center(child: Text('No links yet'))
                      : ListView.separated(
                          itemCount: state.links.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = state.links[index];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                item.code,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                item.longUrl,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text('Clicks ${item.clickCount}'),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
