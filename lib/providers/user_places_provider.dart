import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api_client.dart';
import '../data/repositories/place_repository.dart';
import '../models/geo_point.dart';
import '../models/place_model.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

// -----------------------------------------------------------------------------
// Hesap: takma ad + backend'in verdiği token (telefonda saklanır)
// -----------------------------------------------------------------------------
class Account {
  final String nickname;
  final String? token;
  const Account(this.nickname, this.token);
}

class AccountNotifier extends StateNotifier<Account> {
  AccountNotifier(this._api) : super(const Account('', null)) {
    _ready = _load();
  }

  final ApiClient _api;
  late final Future<void> _ready;
  static const _nickKey = 'nickname_v1', _tokenKey = 'api_token_v1';

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      state = Account(p.getString(_nickKey) ?? '', p.getString(_tokenKey));
      _api.token = state.token;
    } catch (_) {}
  }

  /// Bu takma adla kayıtlı değilsek backend'e kaydolur.
  /// Ad başkasına aitse [ApiException] (409) fırlatır.
  Future<void> ensure(String nickname) async {
    await _ready;
    final nick = nickname.trim();
    if (state.token != null &&
        state.nickname.toLowerCase() == nick.toLowerCase()) {
      return;
    }
    final res = await _api.register(nick);
    state = Account(res['nickname'] as String, res['token'] as String);
    _api.token = state.token;
    final p = await SharedPreferences.getInstance();
    await p.setString(_nickKey, state.nickname);
    await p.setString(_tokenKey, state.token!);
  }

  Future<void> waitReady() => _ready;
}

final accountProvider = StateNotifierProvider<AccountNotifier, Account>(
    (ref) => AccountNotifier(ref.watch(apiClientProvider)));

/// Ekranların kullandığı takma ad.
final nicknameProvider =
    Provider<String>((ref) => ref.watch(accountProvider).nickname);

// -----------------------------------------------------------------------------
// Oylar ve güven (değerler backend'den gelir)
// -----------------------------------------------------------------------------
class PlaceVotes {
  final int up;
  final int down;

  /// Bu kullanıcının oyu: 1, -1 ya da 0 (oy vermedi).
  final int mine;
  const PlaceVotes({this.up = 0, this.down = 0, this.mine = 0});

  int get total => up + down;
}

/// Bir önericinin güvenilirliği: önerdiği tüm mekanlara gelen oylardan.
/// Backend'deki formülle aynıdır (backend/lib/database.dart → trustOf).
class AuthorTrust {
  final int up;
  final int down;
  const AuthorTrust(this.up, this.down);

  int get total => up + down;

  /// 0-100. Az oyda uç değerlere kaçmasın diye 2 olumlu + 1 olumsuz
  /// "varsayılan oy" eklenir (yeni önerici ~%67'den başlar).
  int get percent => ((up + 2) / (total + 3) * 100).round();

  String get label {
    if (total < 3) return 'Yeni Önerici';
    if (percent >= 85) return 'Çok Güvenilir';
    if (percent >= 65) return 'Güvenilir';
    return 'Az Güvenilir';
  }

  /// Sıralamada kullanılacak skor (50-100).
  int get score => 50 + percent ~/ 2;

  static AuthorTrust of(
      String? author, List<PlaceModel> places, Map<String, PlaceVotes> votes) {
    var up = 0, down = 0;
    for (final p in places) {
      if (p.authorName == null || p.authorName != author) continue;
      final v = votes[p.id];
      if (v == null) continue;
      up += v.up;
      down += v.down;
    }
    return AuthorTrust(up, down);
  }
}

// -----------------------------------------------------------------------------
// Topluluk önerileri: backend'deki mekanlar, oylar, öneren güvenleri
// -----------------------------------------------------------------------------
class CommunityState {
  final List<PlaceModel> places;
  final Map<String, PlaceVotes> votes;

  /// Takma ad -> backend'in hesapladığı güven (tüm şehirlerdeki oylar).
  final Map<String, AuthorTrust> trust;
  final Set<String> loadedCities;
  const CommunityState({
    this.places = const [],
    this.votes = const {},
    this.trust = const {},
    this.loadedCities = const {},
  });

  CommunityState copyWith({
    List<PlaceModel>? places,
    Map<String, PlaceVotes>? votes,
    Map<String, AuthorTrust>? trust,
    Set<String>? loadedCities,
  }) =>
      CommunityState(
        places: places ?? this.places,
        votes: votes ?? this.votes,
        trust: trust ?? this.trust,
        loadedCities: loadedCities ?? this.loadedCities,
      );
}

class CommunityNotifier extends StateNotifier<CommunityState> {
  CommunityNotifier(this._api, this._account) : super(const CommunityState());

  final ApiClient _api;
  final AccountNotifier _account;
  final Map<String, Future<void>> _loading = {};

  /// Kullanıcı önerileri gerçek ziyaretçi beğenisi olduğu için sıralamada
  /// üst sıralara çıksın (güven skoru gelene kadarki varsayılan).
  static const recommendedScore = 95;

  static String _key(int id) => 'api_$id';
  static int _idOf(String key) => int.parse(key.substring(4));

  /// Şehrin önerilerini backend'den çeker (şehir başına bir kez; [force]
  /// ile yenilenir). Sunucuya ulaşılamazsa sessizce boş kalır.
  Future<void> loadCity(String cityId, {bool force = false}) {
    if (!force && state.loadedCities.contains(cityId)) return Future.value();
    return _loading[cityId] ??= _fetch(cityId).whenComplete(() {
      _loading.remove(cityId);
    });
  }

  Future<void> _fetch(String cityId) async {
    await _account.waitReady();
    try {
      final list = await _api.places(cityId);
      final places = <PlaceModel>[];
      final votes = {...state.votes};
      final trust = {...state.trust};
      for (final j in list) {
        places.add(_place(j));
        _absorb(j, votes, trust);
      }
      state = state.copyWith(
        places: [
          ...places,
          ...state.places.where((p) => p.cityId != cityId),
        ],
        votes: votes,
        trust: trust,
        loadedCities: {...state.loadedCities, cityId},
      );
    } on ApiException {
      // Backend kapalıysa uygulama OSM verisiyle çalışmaya devam eder.
    }
  }

  void _absorb(Map<String, dynamic> j, Map<String, PlaceVotes> votes,
      Map<String, AuthorTrust> trust) {
    final v = j['votes'] as Map<String, dynamic>;
    votes[_key(j['id'] as int)] = PlaceVotes(
        up: v['up'] as int, down: v['down'] as int, mine: v['mine'] as int);
    final t = j['authorTrust'] as Map<String, dynamic>;
    trust[j['author'] as String] =
        AuthorTrust(t['up'] as int, t['down'] as int);
  }

  PlaceModel _place(Map<String, dynamic> j) {
    final note = (j['note'] as String?)?.trim() ?? '';
    return PlaceModel(
      id: _key(j['id'] as int),
      cityId: j['cityId'] as String,
      name: j['name'] as String,
      categoryId: j['categoryId'] as String,
      subCategoryIds: (j['subCategoryIds'] as List).cast<String>(),
      whyHere:
          note.isEmpty ? 'Bir kullanıcı bu mekanı çok beğenip önerdi.' : note,
      address: j['address'] as String? ?? '',
      location: GeoPoint(
          (j['lat'] as num).toDouble(), (j['lng'] as num).toDouble()),
      infoScore: recommendedScore,
      source: PlaceSource.user,
      authorName: j['author'] as String,
    );
  }

  Future<void> add({
    required String cityId,
    required String name,
    required String categoryId,
    required List<String> subCategoryIds,
    required GeoPoint location,
    required String address,
    required String note,
    required String authorName,
  }) async {
    await _account.ensure(authorName);
    final j = await _api.createPlace({
      'cityId': cityId,
      'name': name.trim(),
      'categoryId': categoryId,
      'subCategoryIds': subCategoryIds,
      'lat': location.lat,
      'lng': location.lng,
      'address': address.trim(),
      'note': note.trim(),
    });
    final votes = {...state.votes};
    final trust = {...state.trust};
    _absorb(j, votes, trust);
    state = state.copyWith(
        places: [_place(j), ...state.places], votes: votes, trust: trust);
  }

  Future<void> remove(String id) async {
    await _api.deletePlace(_idOf(id));
    state = state.copyWith(
        places: state.places.where((p) => p.id != id).toList());
  }

  /// [value]: 1 beğendim, -1 beğenmedim. Aynı oya tekrar basmak oyu geri alır.
  Future<void> vote(String placeId, int value) async {
    final account = _account.state;
    if (account.token == null) {
      throw const ApiException(
          401, 'Oy vermek için önce bir mekan önerip takma ad al.');
    }
    final current = state.votes[placeId]?.mine ?? 0;
    final j = await _api.vote(_idOf(placeId), current == value ? 0 : value);
    final votes = {...state.votes};
    final trust = {...state.trust};
    _absorb(j, votes, trust);
    state = state.copyWith(votes: votes, trust: trust);
  }

  /// Seçilen şehir ve kategorilere uyan kullanıcı mekanları.
  static List<PlaceModel> matching(List<PlaceModel> all, String cityId,
      List<CategorySelection> selections) {
    return all.where((p) {
      if (p.cityId != cityId) return false;
      return selections.any((s) =>
          s.categoryId == p.categoryId &&
          (s.subCategoryIds.isEmpty ||
              p.subCategoryIds.isEmpty ||
              p.subCategoryIds.any(s.subCategoryIds.contains)));
    }).toList();
  }
}

/// Eski adla erişim (testler ve ekranlar).
typedef UserPlacesNotifier = CommunityNotifier;

final communityProvider =
    StateNotifierProvider<CommunityNotifier, CommunityState>((ref) =>
        CommunityNotifier(ref.watch(apiClientProvider),
            ref.watch(accountProvider.notifier)));

final userPlacesProvider =
    Provider<List<PlaceModel>>((ref) => ref.watch(communityProvider).places);

final votesProvider = Provider<Map<String, PlaceVotes>>(
    (ref) => ref.watch(communityProvider).votes);

final authorTrustProvider = Provider.family<AuthorTrust, String?>((ref, a) {
  final c = ref.watch(communityProvider);
  return c.trust[a] ?? AuthorTrust.of(a, c.places, c.votes);
});
