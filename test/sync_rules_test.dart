import 'package:flutter_test/flutter_test.dart';
import 'package:tripnest/data/sync/sync_service.dart';

void main() {
  group('SyncService.shouldApplyRemote (conflict resolution)', () {
    test('record unknown locally -> apply remote', () {
      expect(SyncService.shouldApplyRemote(hasLocal: false, remoteUpdatedAt: 5), isTrue);
    });
    test('local record has unsynced changes -> keep local', () {
      expect(
        SyncService.shouldApplyRemote(hasLocal: true, localDirty: true, localUpdatedAt: 1, remoteUpdatedAt: 99),
        isFalse,
      );
    });
    test('clean local, newer remote -> apply remote', () {
      expect(
        SyncService.shouldApplyRemote(hasLocal: true, localUpdatedAt: 10, remoteUpdatedAt: 20),
        isTrue,
      );
    });
    test('clean local, same or older remote -> keep local', () {
      expect(SyncService.shouldApplyRemote(hasLocal: true, localUpdatedAt: 10, remoteUpdatedAt: 10), isFalse);
      expect(SyncService.shouldApplyRemote(hasLocal: true, localUpdatedAt: 10, remoteUpdatedAt: 3), isFalse);
    });
  });
}
