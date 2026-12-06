import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medkerala/bootstrap.dart';
import 'package:medkerala/core/realtime/ws_client.dart';
import 'package:medkerala/core/realtime/ws_event.dart';
import 'package:medkerala/core/storage/secure_store.dart';

final wsClientProvider =
    Provider.autoDispose.family<WsClient, String>((ref, path) {
  final config = ref.watch(appConfigProvider);
  final secureStore = ref.watch(secureStoreProvider);

  final client = WsClient(
    baseWsUrl: config.wsV1BaseUrl,
    path: path,
    getAccessToken: secureStore.getAccessToken,
  );

  unawaited(client.connect());
  ref.onDispose(() {
    unawaited(client.dispose());
  });

  return client;
});

final wsChannelProvider =
    StreamProvider.autoDispose.family<WsEvent, String>((ref, path) {
  final client = ref.watch(wsClientProvider(path));
  return client.events;
});
