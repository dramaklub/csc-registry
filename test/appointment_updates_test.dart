import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:theregistry/appointment_detail.dart';
import 'package:theregistry/appointment_repository.dart';

class _Repository extends AppointmentRepository {
  _Repository(super.client);
  final reads = <Completer<AppointmentDetail?>>[];
  @override
  Future<AppointmentDetail?> loadDetail(String id) {
    reads.add(Completer<AppointmentDetail?>());
    return reads.last.future;
  }
}

void main() {
  test(
    'local readiness refresh coalesces in-flight reads on one subscription',
    () async {
      final client = SupabaseClient('http://localhost', 'test');
      final repo = _Repository(client);
      final refresh = StreamController<void>.broadcast(sync: true);
      final snapshots = <AppointmentDetail?>[];
      final sub = repo
          .watchDetail('room', refresh: refresh.stream)
          .listen(snapshots.add);
      try {
        refresh.add(null);
        refresh.add(null);
        expect(repo.reads.length, 1);
        repo.reads.first.complete(null);
        await Future<void>.delayed(Duration.zero);
        expect(repo.reads.length, 2);
        repo.reads.last.complete(null);
        await Future<void>.delayed(Duration.zero);
        expect(snapshots.length, 2);
      } finally {
        await sub.cancel();
        await refresh.close();
        await client.dispose();
      }
    },
  );
}
