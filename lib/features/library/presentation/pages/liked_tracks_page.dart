import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:music_are/core/di/injection.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/models/media_item_metadata.dart';
import 'package:music_are/core/models/media_type.dart';
import 'package:music_are/core/notice/notice_bus.dart';
import 'package:music_are/core/widgets/dialogs.dart';
import 'package:music_are/core/widgets/error_card.dart';
import 'package:music_are/core/widgets/info_card.dart';
import 'package:music_are/core/widgets/media/sliver_media_scaffold.dart';
import 'package:music_are/core/widgets/media/sliver_track_list.dart';
import 'package:music_are/core/widgets/skeletons/sliver_skeleton_track_list.dart';
import 'package:music_are/features/library/presentation/cubit/liked_tracks_cubit.dart';
import 'package:music_are/features/library/presentation/cubit/liked_tracks_state.dart';
import 'package:music_are/features/library/presentation/utils/collection_actions.dart';
import 'package:music_are/features/library/presentation/utils/track_actions.dart';
import 'package:music_are/features/player/presentation/cubit/player_cubit.dart';
import 'package:music_are/features/plugin/metadata/data/repositories/library_repository.dart';
import 'package:music_are/features/plugin/metadata/presentation/cubit/user_cubit.dart';

class LikedTracksPage extends StatelessWidget {
  const LikedTracksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LikedTracksCubit>(
      create: (context) =>
          LikedTracksCubit(
            sl<LibraryRepository>(),
            sl<NoticeBus>(),
            savedMedia: sl<UserSavedMediaIndex>(),
            favorites: sl<UserFavorites>(),
          )..load(),
      child: const _LikedSongsView(),
    );
  }
}

class _LikedSongsView extends StatelessWidget {
  const _LikedSongsView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LikedTracksCubit, LikedTracksState>(
      builder: (context, state) {
        final section = state.tracks;
        final result = section.data;
        final items = result.items;
        final l10n = context.l10n;
        final isInitialLoading = section.isLoading && items.isEmpty;
        final hasUnknownTotal =
            isInitialLoading || (section.error != null && items.isEmpty);
        final metadata = MediaItemMetadata(
          title: l10n.likedSongs,
          mediaType: MediaType.playlist,
          subtitle: hasUnknownTotal
              ? l10n.likedSongsTrackCountLoading
              : l10n.likedSongsTrackCount(result.total),
          coverIcon: Icons.favorite_rounded,
        );
        if (section.error != null && items.isEmpty) {
          return SliverMediaScaffold(
            metadata: metadata,
            statusCard: ErrorCard(
              error: section.error!,
              onRetry: () => context.read<LikedTracksCubit>().load(),
            ),
          );
        }
        if (isInitialLoading) {
          return SliverMediaScaffold(
            metadata: metadata,
            slivers: const [
              SliverSkeletonTrackList(count: 6, showActions: true),
            ],
          );
        }
        if (items.isEmpty) {
          return SliverMediaScaffold(
            metadata: metadata,
            statusCard: InfoCard(
              title: l10n.likedSongsEmptyTitle,
              message: l10n.likedSongsEmptyMessage,
              icon: Icons.favorite_border_rounded,
            ),
          );
        }
        return SliverMediaScaffold(
          metadata: metadata,
          slivers: [
            SliverTrackList(
              tracks: items,
              listType: MediaType.playlist,
              hasMore: items.length < result.total,
              loadMoreError: section.error,
              onPlayAll: () => CollectionActions.playAll(
                context,
                tracks: items,
                pending: context.read<LikedTracksCubit>().pendingSource(),
              ),
              onShuffle: () => CollectionActions.playShuffled(
                context,
                tracks: items,
                pending: context.read<LikedTracksCubit>().pendingSource(),
              ),
              onLoadMore: () => context.read<LikedTracksCubit>().loadMore(),
              activeTrackId: context.select<PlayerCubit, String?>(
                (c) => c.state.currentTrack?.id,
              ),
              onTrackTap: (track) {
                final index = items.indexOf(track);
                context.read<PlayerCubit>().playQueue(
                  items,
                  index: index >= 0 ? index : 0,
                  pending: context.read<LikedTracksCubit>().pendingSource(),
                );
              },
              onTrackOptionsTap: (track) =>
                  TrackActions.showOptions(context, track),
              confirmTrackDismiss: (track) => Dialogs.confirm(
                context,
                title: l10n.removeFromFavoritesTitle,
                message: l10n.removeFromFavoritesMessage(track.name),
                confirmLabel: l10n.remove,
              ),
              onTrackDismissed: (track) =>
                  context.read<LikedTracksCubit>().removeTrack(track),
            ),
          ],
        );
      },
    );
  }
}
