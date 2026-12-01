import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:pkljourney/services/location_service.dart';
import 'package:pkljourney/theme/app_theme.dart';
import 'package:pkljourney/widgets/app_widgets.dart';

void main() {
  testWidgets('Placement detail modal bottom sheet opens and closes via X, Tutup, and barrier', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => WhiteCard(
              onTap: () {
                showModalBottomSheet<void>(
                  context: context,
                  useRootNavigator: true,
                  isScrollControlled: true,
                  isDismissible: true,
                  enableDrag: true,
                  backgroundColor: Colors.transparent,
                  builder: (sheetContext) => Container(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              const Expanded(child: Text('Sarastya Agility Innovations')),
                              IconButton(
                                onPressed: () => Navigator.of(sheetContext).pop(),
                                tooltip: 'Tutup',
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                          Flexible(
                            child: SingleChildScrollView(
                              child: SizedBox(
                                height: 165,
                                child: IgnorePointer(
                                  child: FlutterMap(
                                    options: const MapOptions(
                                      initialCenter: LatLng(-6.2, 106.8),
                                      initialZoom: 18,
                                      interactionOptions: InteractionOptions(
                                        flags: InteractiveFlag.none,
                                      ),
                                    ),
                                    children: [
                                      CircleLayer(
                                        circles: [
                                          CircleMarker(
                                            point: const LatLng(-6.2, 106.8),
                                            radius: LocationService.maxAttendanceRadiusMeters,
                                            useRadiusInMeter: true,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ElevatedButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Tempat Praktik Card'),
            ),
          ),
        ),
      ),
    );

    // 1. Tap card to open, then close via Tutup button
    await tester.tap(find.text('Tempat Praktik Card'));
    await tester.pumpAndSettle();
    expect(find.text('Sarastya Agility Innovations'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('Sarastya Agility Innovations'), findsNothing);

    // 2. Tap card to open, then close via X icon button
    await tester.tap(find.text('Tempat Praktik Card'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Sarastya Agility Innovations'), findsNothing);

    // 3. Tap card to open, then close via outside barrier
    await tester.tap(find.text('Tempat Praktik Card'));
    await tester.pumpAndSettle();
    expect(find.text('Sarastya Agility Innovations'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Sarastya Agility Innovations'), findsNothing);
  });
}
