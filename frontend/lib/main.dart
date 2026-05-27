import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'firebase_options.dart'; // ✅ ADDED

import 'features/auth/data/auth_repository.dart';
import 'features/shortener/presentation/shortener_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform, // ✅ FIXED
  );

  runApp(const ProviderScope(child: UrlShortenerApp()));
}

class UrlShortenerApp extends StatelessWidget {
  const UrlShortenerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'URL Shortener',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const ShortenerScreen(),
    );
  }
}

class ShortenerScreen extends ConsumerStatefulWidget {
  const ShortenerScreen({super.key});

  @override
  ConsumerState<ShortenerScreen> createState() => _ShortenerScreenState();
}

class _ShortenerScreenState extends ConsumerState<ShortenerScreen> {
  final _urlController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isAuthLoading = false;
  String? _authError;
  String? _historyLoadedForUid;

  @override
  void dispose() {
    _urlController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _isAuthLoading = true;
      _authError = null;
    });
    try {
      await ref.read(authRepositoryProvider).signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      setState(() {
        _authError = _firebaseAuthErrorMessage(e);
      });
    } finally {
      setState(() => _isAuthLoading = false);
    }
  }

  Future<void> _register() async {
    setState(() {
      _isAuthLoading = true;
      _authError = null;
    });
    try {
      await ref.read(authRepositoryProvider).register(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      setState(() {
        _authError = _firebaseAuthErrorMessage(e);
      });
    } finally {
      setState(() => _isAuthLoading = false);
    }
  }

  String _firebaseAuthErrorMessage(FirebaseAuthException exception) {
    switch (exception.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'email-already-in-use':
        return 'That email is already registered.';
      case 'weak-password':
        return 'Password should be at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shortenerControllerProvider);
    final notifier = ref.read(shortenerControllerProvider.notifier);
    final authState = ref.watch(authStateProvider);
    final user = authState.value;
    final messenger = ScaffoldMessenger.of(context);

    if (user != null && _historyLoadedForUid != user.uid && !state.isFetchingLinks) {
      _historyLoadedForUid = user.uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        notifier.fetchLinks();
      });
    }
    if (user == null && _historyLoadedForUid != null) {
      _historyLoadedForUid = null;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('URL Shortener')),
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
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
              ),
            ),
            const SizedBox(height: 12),
            if (user == null)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isAuthLoading ? null : _register,
                      child: const Text('Register'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isAuthLoading ? null : _signIn,
                      child: _isAuthLoading
                          ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Text('Sign In'),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Signed in as ${user.email ?? user.uid}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await ref.read(authRepositoryProvider).signOut();
                      ref.invalidate(shortenerControllerProvider);
                    },
                    child: const Text('Sign Out'),
                  ),
                ],
              ),
            if (_authError != null)
              Text(
                _authError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: state.isLoading || user == null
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
                  Expanded(child: SelectableText('Short URL: ${state.shortUrl}')),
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
                  onPressed: user == null || state.isFetchingLinks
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
                      style: const TextStyle(fontWeight: FontWeight.w600),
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