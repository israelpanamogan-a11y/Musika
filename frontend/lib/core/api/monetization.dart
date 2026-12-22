import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dio_client.dart';
import 'models.dart';

/// The public monetization phase status. Falls back to the Phase 1 defaults
/// when the API is unavailable, so public pages can still render honestly.
final monetizationProvider = FutureProvider.autoDispose<MonetizationStatus>((ref) async {
  try {
    final res = await ref.watch(dioProvider).get('/monetization');
    final status = MonetizationStatus.fromJson(res.data as Map<String, dynamic>);
    return status.phases.isEmpty ? MonetizationStatus.defaults() : status;
  } on DioException {
    return MonetizationStatus.defaults();
  } catch (_) {
    return MonetizationStatus.defaults();
  }
});
