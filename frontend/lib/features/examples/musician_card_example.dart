/// A small example screen for [MusicianCard].
library;

import 'package:flutter/material.dart';

import '../../core/widgets/musician_card.dart';

class MusicianCardExampleScreen extends StatelessWidget {
  const MusicianCardExampleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MusicianCardColors.pageBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text(
                'Musicians',
                style: TextStyle(
                  color: MusicianCardColors.name,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 16.0;
                  const columns = 2;
                  // Exact cell height, so the square artwork never overflows.
                  final cardWidth =
                      (constraints.maxWidth - gap * (columns - 1) - 32) /
                      columns;
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: 2,
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: gap,
                      crossAxisSpacing: gap,
                      mainAxisExtent: cardWidth + 66,
                    ),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return const MusicianCard(
                          name: 'Aria Santos',
                          city: 'Cebu',
                          category: 'Vocalist',
                          statusLabel: 'NEW',
                          variant: MusicianCardVariant.green,
                          animate: true,
                        );
                      }
                      return const MusicianCard(
                        name: 'DJ Kiko Beats',
                        city: 'Cebu',
                        category: 'EDM',
                        statusLabel: 'NEW',
                        variant: MusicianCardVariant.blue,
                        animate: true,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
