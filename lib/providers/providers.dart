import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/local/local_store.dart';
import '../data/models/dashboard_stats.dart';
import '../data/models/entity.dart';
import '../data/models/expense.dart';
import '../data/models/packing_item.dart';
import '../data/models/stop.dart';
import '../data/models/trip.dart';
import '../data/remote/api_exception.dart';
import '../data/remote/firebase_auth_api.dart';
import '../data/remote/rtdb_api.dart';
import '../data/remote/session.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/record_repository.dart';
import '../data/repositories/trip_repository.dart';
import '../data/sync/sync_service.dart';

// =============================================================== infrastructure
/// Overridden in main() with the real instance.
final sharedPrefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError());

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final localStoreProvider = Provider<LocalStore>((ref) => LocalStore());

final authApiProvider = Provider<FirebaseAuthApi>((ref) => FirebaseAuthApi(ref.watch(httpClientProvider)));

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(authApiProvider), ref.watch(sharedPrefsProvider)),
);

final rtdbApiProvider = Provider<RtdbApi>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  return RtdbApi(
    ref.watch(httpClientProvider),
    ({bool forceRefresh = false}) => auth.validSession(forceRefresh: forceRefresh),
  );
});

final syncServiceProvider = Provider<SyncService>(
  (ref) => SyncService(ref.watch(localStoreProvider), ref.watch(rtdbApiProvider)),
);

// =============================================================== repositories
final stopRepositoryProvider = Provider<RecordRepository<Stop>>(
  (ref) => RecordRepository<Stop>(
    local: ref.watch(localStoreProvider),
    collection: 'stops',
    fromMap: Stop.fromMap,
  ),
);

final expenseRepositoryProvider = Provider<RecordRepository<Expense>>(
  (ref) => RecordRepository<Expense>(
    local: ref.watch(localStoreProvider),
    collection: 'expenses',
    fromMap: Expense.fromMap,
  ),
);

final packingRepositoryProvider = Provider<RecordRepository<PackingItem>>(
  (ref) => RecordRepository<PackingItem>(
    local: ref.watch(localStoreProvider),
    collection: 'packing',
    fromMap: PackingItem.fromMap,
  ),
);

final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => TripRepository(
    local: ref.watch(localStoreProvider),
    children: [
      ref.watch(stopRepositoryProvider),
      ref.watch(expenseRepositoryProvider),
      ref.watch(packingRepositoryProvider),
    ],
  ),
);

// =============================================================== data revision
/// Bumped after every local write and every sync. Providers that read from
/// SQLite `watch` it, so the UI refreshes automatically.
class RevisionNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final revisionProvider = NotifierProvider<RevisionNotifier, int>(RevisionNotifier.new);

// =============================================================== connectivity
bool _isOnline(List<ConnectivityResult> r) => r.any((e) => e != ConnectivityResult.none);

final isOnlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  yield _isOnline(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(_isOnline);
});

// =============================================================== sync
class SyncState {
  final bool syncing;
  final DateTime? lastSync;
  final String? error;
  const SyncState({this.syncing = false, this.lastSync, this.error});

  SyncState copyWith({bool? syncing, DateTime? lastSync, String? error, bool clearError = false}) =>
      SyncState(
        syncing: syncing ?? this.syncing,
        lastSync: lastSync ?? this.lastSync,
        error: clearError ? null : (error ?? this.error),
      );
}

class SyncController extends Notifier<SyncState> {
  @override
  SyncState build() => const SyncState();

  /// Fire-and-forget: sync only when a user is signed in and the device is online.
  void syncIfOnline() {
    final online = ref.read(isOnlineProvider).valueOrNull ?? false;
    if (online) syncNow();
  }

  Future<void> syncNow() async {
    if (state.syncing || ref.read(authControllerProvider) == null) return;
    state = state.copyWith(syncing: true, clearError: true);
    try {
      await ref.read(syncServiceProvider).sync();
      state = state.copyWith(syncing: false, lastSync: DateTime.now());
    } on ApiException catch (e) {
      state = state.copyWith(
        syncing: false,
        error: e.isNetwork ? 'Offline - changes are saved on this device' : e.message,
      );
    } catch (e) {
      state = state.copyWith(syncing: false, error: 'Sync failed: $e');
    }
    ref.read(revisionProvider.notifier).bump();
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(SyncController.new);

/// Number of local changes not yet on the server.
final pendingCountProvider = FutureProvider<int>((ref) async {
  ref.watch(revisionProvider);
  ref.watch(syncControllerProvider.select((s) => s.syncing));
  return ref.read(localStoreProvider).pendingCount();
});

// =============================================================== auth
class AuthController extends Notifier<Session?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Session? build() => _repo.loadSession();

  /// Returns an error message, or null on success.
  Future<String?> login(String email, String password) =>
      _run(() => _repo.login(email, password));

  Future<String?> register(String email, String password) =>
      _run(() => _repo.register(email, password));

  Future<String?> _run(Future<Session> Function() action) async {
    try {
      state = await action();
      ref.read(syncControllerProvider.notifier).syncNow();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Something went wrong. Please try again';
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    await ref.read(localStoreProvider).clearAll();
    state = null;
    ref.read(revisionProvider.notifier).bump();
  }
}

final authControllerProvider = NotifierProvider<AuthController, Session?>(AuthController.new);

// =============================================================== trips
class TripsNotifier extends AsyncNotifier<List<Trip>> {
  TripRepository get _repo => ref.read(tripRepositoryProvider);

  @override
  Future<List<Trip>> build() async {
    ref.watch(revisionProvider);
    final list = await _repo.getAll();
    list.sort((a, b) => a.startDate.compareTo(b.startDate));
    return list;
  }

  Future<void> save(Trip trip) async {
    await _repo.save(trip);
    _changed();
  }

  Future<void> remove(String id) async {
    // Optimistic update: Dismissible requires the item to disappear immediately.
    final current = state.valueOrNull;
    if (current != null) state = AsyncData(current.where((t) => t.id != id).toList());
    await _repo.deleteTrip(id);
    _changed();
  }

  void _changed() {
    ref.read(revisionProvider.notifier).bump();
    ref.read(syncControllerProvider.notifier).syncIfOnline();
  }
}

final tripsProvider = AsyncNotifierProvider<TripsNotifier, List<Trip>>(TripsNotifier.new);

final tripByIdProvider = FutureProvider.family<Trip?, String>((ref, id) async {
  ref.watch(revisionProvider);
  return ref.read(tripRepositoryProvider).getById(id);
});

// =============================================================== child collections
/// Generic notifier for records that belong to a trip (family argument = tripId).
abstract class ChildListNotifier<T extends Entity> extends FamilyAsyncNotifier<List<T>, String> {
  RecordRepository<T> get repo;
  int compare(T a, T b);

  @override
  Future<List<T>> build(String tripId) async {
    ref.watch(revisionProvider);
    final list = await repo.getAll(parentId: tripId);
    list.sort(compare);
    return list;
  }

  Future<void> save(T entity) async {
    await repo.save(entity);
    _changed();
  }

  Future<void> remove(String id) async {
    final current = state.valueOrNull;
    if (current != null) state = AsyncData(current.where((e) => e.id != id).toList());
    await repo.delete(id);
    _changed();
  }

  void _changed() {
    ref.read(revisionProvider.notifier).bump();
    ref.read(syncControllerProvider.notifier).syncIfOnline();
  }
}

class StopsNotifier extends ChildListNotifier<Stop> {
  @override
  RecordRepository<Stop> get repo => ref.read(stopRepositoryProvider);

  @override
  int compare(Stop a, Stop b) {
    final byDay = a.day.compareTo(b.day);
    return byDay != 0 ? byDay : a.time.compareTo(b.time);
  }
}

class ExpensesNotifier extends ChildListNotifier<Expense> {
  @override
  RecordRepository<Expense> get repo => ref.read(expenseRepositoryProvider);

  @override
  int compare(Expense a, Expense b) => b.date.compareTo(a.date);
}

class PackingNotifier extends ChildListNotifier<PackingItem> {
  @override
  RecordRepository<PackingItem> get repo => ref.read(packingRepositoryProvider);

  @override
  int compare(PackingItem a, PackingItem b) {
    if (a.packed != b.packed) return a.packed ? 1 : -1; // unpacked first
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}

final stopsProvider =
    AsyncNotifierProvider.family<StopsNotifier, List<Stop>, String>(StopsNotifier.new);
final expensesProvider =
    AsyncNotifierProvider.family<ExpensesNotifier, List<Expense>, String>(ExpensesNotifier.new);
final packingProvider =
    AsyncNotifierProvider.family<PackingNotifier, List<PackingItem>, String>(PackingNotifier.new);

// =============================================================== dashboard
final dashboardProvider = FutureProvider<DashboardStats>((ref) async {
  ref.watch(revisionProvider);
  final trips = await ref.read(tripRepositoryProvider).getAll();
  final expenses = await ref.read(expenseRepositoryProvider).getAll();
  return DashboardStats.compute(trips, expenses);
});
