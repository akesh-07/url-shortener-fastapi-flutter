import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/auth_repository.dart';
import '../data/link_item.dart';
import '../data/shortener_api.dart';

class ShortenerState {
  const ShortenerState({
    this.shortUrl,
    this.links = const [],
    this.isLoading = false,
    this.isFetchingLinks = false,
    this.error,
  });

  final String? shortUrl;
  final List<LinkItem> links;
  final bool isLoading;
  final bool isFetchingLinks;
  final String? error;

  ShortenerState copyWith({
    String? shortUrl,
    List<LinkItem>? links,
    bool? isLoading,
    bool? isFetchingLinks,
    String? error,
  }) {
    return ShortenerState(
      shortUrl: shortUrl ?? this.shortUrl,
      links: links ?? this.links,
      isLoading: isLoading ?? this.isLoading,
      isFetchingLinks: isFetchingLinks ?? this.isFetchingLinks,
      error: error,
    );
  }
}

class ShortenerController extends StateNotifier<ShortenerState> {
  ShortenerController(this._api, this._authRepository)
      : super(const ShortenerState());

  final ShortenerApi _api;
  final AuthRepository _authRepository;

  Future<void> createShortUrl({
    required String longUrl,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final token = await _authRepository.getIdToken();
      if (token == null || token.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          error: 'You need to sign in before shortening URLs.',
        );
        return;
      }

      final shortUrl = await _api.shortenUrl(longUrl, token);
      state = state.copyWith(shortUrl: shortUrl, isLoading: false, error: null);
      await fetchLinks(showError: false);
    } on ShortenerApiException catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.message,
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to shorten URL. Please try again.',
      );
    }
  }

  Future<void> fetchLinks({bool showError = true}) async {
    state = state.copyWith(isFetchingLinks: true, error: showError ? null : state.error);
    try {
      final token = await _authRepository.getIdToken();
      if (token == null || token.isEmpty) {
        state = state.copyWith(
          isFetchingLinks: false,
          links: const [],
          error: 'Sign in to load your link history.',
        );
        return;
      }

      final links = await _api.fetchLinks(token);
      state = state.copyWith(
        links: links,
        isFetchingLinks: false,
      );
    } on ShortenerApiException catch (e) {
      state = state.copyWith(
        isFetchingLinks: false,
        error: showError ? e.message : state.error,
      );
    } catch (_) {
      state = state.copyWith(
        isFetchingLinks: false,
        error: showError ? 'Could not load link history.' : state.error,
      );
    }
  }
}

final shortenerControllerProvider =
    StateNotifierProvider<ShortenerController, ShortenerState>((ref) {
  return ShortenerController(
    ref.watch(shortenerApiProvider),
    ref.watch(authRepositoryProvider),
  );
});
