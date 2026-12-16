import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:musicare_host_sdk/metadata.dart';
import 'package:music_are/core/l10n/l10n_extension.dart';
import 'package:music_are/core/models/media_item_metadata.dart';
import 'package:music_are/core/models/media_type.dart';
import 'package:music_are/core/models/section_state.dart';
import 'package:music_are/core/router/app_navigator.dart';
import 'package:music_are/core/widgets/media/media_card.dart';
import 'package:music_are/core/widgets/media/media_card_error.dart';
import 'package:music_are/core/widgets/media/media_card_metrics.dart';
import 'package:music_are/core/widgets/media/paginated_media_grid.dart';
import 'package:music_are/features/library/presentation/cubit/library_cubit.dart';
import 'package:music_are/features/library/presentation/cubit/library_state.dart';

class LibraryPlaylistsTab extends StatelessWidget {
  final SectionState<PaginatedResult<Playlist>> section;

  const LibraryPlaylistsTab({super.key, required this.section});

  @override
  Widget build(BuildContext context) {
    final items = section.data.items;
    final children = <Widget>[
      MediaCard.fromMetadata(
        metadata: MediaItemMetadata(
          title: context.l10n.likedSongs,
          mediaType: MediaType.playlist,
          subtitle: '',
          coverIcon: Icons.favorite_rounded,
        ),
        onTap: () => AppNavigator.toLikedTracks(context),
      ),
      if (section.error != null && items.isEmpty)
        MediaCardError(
          title: context.l10n.libraryPlaylistsTab,
          error: section.error!,
          onRetry: () => context.read<LibraryCubit>().loadAll(),
        ),
      ...MediaCard.list(context, items),
    ];

    return RefreshIndicator(
      onRefresh: () =>
          context.read<LibraryCubit>().refresh(LibrarySection.playlists),
      child: PaginatedMediaGrid(
        hasMore: items.length < section.data.total,
        isLoadingMore: section.isLoading,
        onLoadMore: () =>
            context.read<LibraryCubit>().loadMore(LibrarySection.playlists),
        // Bottom room so the "New playlist" FAB never covers the last row.
        padding: EdgeInsets.fromLTRB(
          MediaCardMetrics.edgeInset,
          MediaCardMetrics.edgeInset,
          MediaCardMetrics.edgeInset,
          MediaCardMetrics.edgeInset + 72,
        ),
        children: children,
      ),
    );
  }
}
