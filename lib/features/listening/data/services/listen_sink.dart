import 'package:musicare_host_sdk/metadata.dart';

abstract interface class ListenSink {
  Future<void> submit(ListenEvent event);
}
