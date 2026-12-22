import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/dio_client.dart';
import '../../core/api/models.dart';
import '../../core/theme/musika_theme.dart';
import '../../core/widgets/musika_widgets.dart';
import 'sections/gigs_band.dart';
import 'sections/hero_section.dart';
import 'sections/pricing_teaser.dart';
import 'sections/search_section.dart';
import 'sections/songs_band.dart';
import 'sections/talent_section.dart';

/// The badge a talent card shows — the same mix of signals the reference
/// uses: rating first, then availability.
String _badgeFor(Musician m) {
  final rating = m.averageRating;
  if (rating != null && rating >= 4.9) return 'Top rated';
  if (rating != null && rating >= 4.7) return 'In demand';
  if (rating != null && rating >= 4.4) return 'For you';
  return m.available ? 'New' : 'Open to work';
}

/// The signed-out landing page: hero, the find-your-people panel, featured
/// talent, open gigs, fresh tracks and the join card.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Future<MusikaPage<Musician>>? _musicians;
  Future<MusikaPage<Gig>>? _gigs;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final dio = ref.read(dioProvider);
    setState(() {
      _musicians = dio.get('/musicians', queryParameters: {'limit': 8}).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Musician.fromJson),
          );
      _gigs = dio.get('/gigs', queryParameters: {'status': 'open', 'limit': 3, 'sort': 'date'}).then(
            (r) => pageFrom(r.data as Map<String, dynamic>, Gig.fromJson),
          );
    });
  }

  void _search(String query, String location) {
    final params = <String, String>{
      if (query.isNotEmpty) 'q': query,
      if (location.isNotEmpty) 'location': location,
    };
    context.go(Uri(path: '/musicians', queryParameters: params.isEmpty ? null : params).toString());
  }

  void _genre(String genre) => context.go('/musicians?genre=${Uri.encodeComponent(genre)}');

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ---------------- Hero ----------------
        Container(
          width: double.infinity,
          color: MusikaColors.bg,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 58, 28, 40),
                child: HomeHero(
                  headlineName: 'Luna Acoustic',
                  headlineRole: 'Vocalist & songwriter',
                  headlineLocation: 'Manila',
                  onFindMusician: () => context.go('/musicians'),
                  onPostGig: () => context.go('/gigs/new'),
                ),
              ),
            ),
          ),
        ),

        // ---------------- Find your people ----------------
        Container(
          color: MusikaColors.bg,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: SoundSearchPanel(onSearch: _search, onGenre: _genre),
              ),
            ),
          ),
        ),

        // ---------------- Talent ----------------
        FutureBuilder<MusikaPage<Musician>>(
          future: _musicians,
          builder: (context, snap) {
            final artists = snap.data?.items ?? const <Musician>[];
            return Container(
              width: double.infinity,
              color: MusikaColors.bg,
              padding: const EdgeInsets.fromLTRB(28, 62, 28, 0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHead(
                        eyebrow: 'The people behind the sound',
                        title: 'Serious talent. Real connection.',
                        action: OutlinedButton(
                          onPressed: () => context.go('/musicians'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            textStyle: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: const Text('Explore all musicians'),
                        ),
                      ),
                      const SizedBox(height: 26),
                      if (snap.connectionState == ConnectionState.waiting)
                        const LoadingView(label: 'Loading musicians...')
                      else if (artists.isEmpty)
                        const EmptyView(title: 'No musicians yet', hint: 'Be the first to join Musika.')
                      else
                        LayoutBuilder(
                          builder: (context, c) {
                            final columns = c.maxWidth > 1000 ? 4 : (c.maxWidth > 640 ? 2 : 1);
                            // Square artwork, so the row height follows the
                            // card width.
                            const gap = 22.0;
                            final cardWidth = (c.maxWidth - gap * (columns - 1)) / columns;
                            return GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: artists.length,
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisSpacing: 30,
                                crossAxisSpacing: gap,
                                mainAxisExtent: cardWidth + 66,
                              ),
                              itemBuilder: (_, i) => MusicianCard(
                                musician: artists[i],
                                badge: _badgeFor(artists[i]),
                                // Every fourth card is blue, as in the
                                // reference; the first one stays spinning
                                // and the rest start on hover.
                                blue: i % 4 == 3,
                                animate: i == 0,
                                onTap: () => context.go('/musicians/${artists[i].id}'),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 56),

        // ---------------- Gigs (light band) ----------------
        FutureBuilder<MusikaPage<Gig>>(
          future: _gigs,
          builder: (context, snap) {
            final gigs = snap.data?.items ?? const <Gig>[];
            return GigsBand(
              gigs: gigs,
              onBrowseAll: () => context.go('/gigs'),
            );
          },
        ),

        // ---------------- Songs ----------------
        FutureBuilder<MusikaPage<Musician>>(
          future: _musicians,
          builder: (context, snap) {
            final artists = snap.data?.items ?? const <Musician>[];
            if (artists.isEmpty) return const SizedBox.shrink();
            return SongsBand(
              artists: artists.take(4).toList(),
              onDiscoverAll: () => context.go('/songs'),
            );
          },
        ),

        // ---------------- Pricing teaser ----------------
        PricingTeaserBand(onSeePricing: () => context.go('/pricing')),

        // ---------------- Join ----------------
        JoinCtaBand(onJoin: () => context.go('/signup')),
      ],
    );
  }
}