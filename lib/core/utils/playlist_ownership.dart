import 'package:musicare_host_sdk/metadata.dart';

extension PlaylistOwnership on Playlist {
  bool isOwnedBy(String? userId) => userId != null && owner.id == userId;
}
