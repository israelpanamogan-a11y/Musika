/// "Discover music" — the community track wall.
library;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/widgets/animated_results.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/musika_widgets.dart';
import '../../core/widgets/page_head.dart';
import 'song_card.dart';

/// The genres the pills narrow the list by.
///
/// Audio hosting is a later phase, so this shows artist cards with
/// placeholder artwork today; the section is wired so real tracks drop
/// straight in.
const _filters = <String, Set<String>?>{
  'All': null,
  'Indie / Folk': {'acoustic', 'folk', 'indie', 'guitar', 'vocalist', 'band', 'classical'},
  'Pop': {'pop', 'r&b'},
  'Electronic': {'edm', 'house', 'electronic', 'producer'},
  'Punk / Soul': {'punk', 'soul', 'hip-hop', 'beatbox'},
};

class SongsScreen extends ConsumerStatefulWidget {
  const SongsScreen({super.key});

  @override
  ConsumerState<SongsScreen> createState() => _SongsScreenState();
}

class _SongsScreenState extends ConsumerState<SongsScreen> {
  Future<MusikaPage<Musician>>? _artists;

  /// Which genre pill is active.
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _artists = ref.read(dioProvider).get('/musicians', queryParameters: {'limit': 12}).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Musician.fromJson),
          );
    });
  }

  /// The artists whose genres fall inside the chosen pill.
  List<Musician> _visible(List<Musician> artists) {
    final wanted = _filters[_filter];
    if (wanted == null) return artists;
    return artists
        .where((a) => a.genres.any((g) => wanted.contains(g.toLowerCase())))
        .toList();
  }

  @override
  Widget build(BuildContext context) => pagePadding(
        maxWidth: 1180,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHead(
              eyebrow: 'Fresh from the community',
              title: 'Discover music',
              subtitle:
                  'Original tracks from independent artists on Musika. Your next favorite starts here.',
              titleSize: 44,
              padding: const EdgeInsets.only(bottom: 26),
              action: ElevatedButton(
                key: const Key('publishSong'),
                onPressed: () => context.go('/signup'),
                child: const Text('Publish a song'),
              ),
            ),

            // --- the genre tabs ----------------------------------------
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final label in _filters.keys)
                  FilterPill(
                    key: Key(
                      'filter-${label.toLowerCase().replaceAll(RegExp(r'[^a-z]+'), '-')}',
                    ),
                    label: label,
                    selected: _filter == label,
                    onTap: () => setState(() => _filter = label),
                  ),
              ],
            ),
            const SizedBox(height: 22),

            // --- the tracks --------------------------------------------
            AnimatedResults<MusikaPage<Musician>>(
              future: _artists,
              resultsKey: 'songs|$_filter',
              loadingLabel: 'Loading music…',
              isEmpty: (page) => page.items.isEmpty,
              errorBuilder: (context, error) => ErrorView(
                message: error is DioException
                    ? parseDioError(error).message
                    : 'Couldn\'t load music. Please retry.',
                onRetry: _load,
              ),
              builder: (context, page) {
                final artists = page.items;
                if (artists.isEmpty) {
                  return const EmptyView(
                    title: 'No tracks yet',
                    hint: 'Be the first to publish a song.',
                  );
                }
                return _SongGrid(artists: _visible(artists));
              },
            ),
          ],
        ),
      );
}

/// The grid of track cards.
class _SongGrid extends StatelessWidget {
  final List<Musician> artists;
  const _SongGrid({required this.artists});

  @override
  Widget build(BuildContext context) {
    if (artists.isEmpty) {
      return const EmptyView(
        title: 'Nothing here',
        hint: 'No artists in that genre yet.',
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final columns = c.maxWidth > 720 ? 4 : (c.maxWidth > 480 ? 2 : 1);
        // The artwork is square when there is room for four across, and a
        // fixed height otherwise, so the card never grows past its slot.
        final square = columns == 4;
        final double? artworkHeight = square ? null : (columns == 2 ? 220.0 : 240.0);
        // A square card is the artwork plus the text block and the padding,
        // so its height follows the column width rather than a fixed number.
        final cellWidth = (c.maxWidth - (columns - 1) * 16) / columns;
        final extent = square ? cellWidth + 114 : artworkHeight! + 142;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: artists.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: extent,
          ),
          itemBuilder: (_, i) => StaggeredReveal(
            index: i,
            child: SongCard(
              artist: artists[i],
              index: i,
              artworkHeight: artworkHeight,
            ),
          ),
        );
      },
    );
  }
}
