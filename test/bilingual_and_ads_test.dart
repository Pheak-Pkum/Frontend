import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/widgets/bilingual_text.dart';
import 'package:frontend/features/home/domain/home_ad.dart';
import 'package:frontend/features/home/presentation/widgets/ad_carousel.dart';
import 'package:frontend/features/home/presentation/widgets/home_hero.dart';

import 'helpers/test_support.dart';

const _first = HomeAd(
  id: 'a1',
  titleKm: 'ការផ្សាយទីមួយ',
  titleEn: 'First promo',
  ctaKm: 'មើល',
  ctaEn: 'View',
  sponsored: true,
);
const _second = HomeAd(
  id: 'a2',
  titleKm: 'ការផ្សាយទីពីរ',
  titleEn: 'Second promo',
  ctaKm: 'មើល',
  ctaEn: 'View',
);

Future<void> _pumpAds(
  WidgetTester tester,
  List<HomeAd> ads, {
  ValueChanged<HomeAd>? onTap,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: AdCarousel(ads: ads, onTap: onTap ?? (_) {}),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('BilingualText puts the Khmer above the English', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BilingualText(
            khmer: 'គ្រួសារ និងមនុស្ស',
            english: 'Family & People',
          ),
        ),
      ),
    );

    final khmer = tester.getTopLeft(find.text('គ្រួសារ និងមនុស្ស'));
    final english = tester.getTopLeft(find.text('Family & People'));
    expect(khmer.dy, lessThan(english.dy));
    expect(khmer.dx, english.dx); // stacked, never side by side

    final khmerStyle = tester
        .widget<Text>(find.text('គ្រួសារ និងមនុស្ស'))
        .style!;
    final englishStyle = tester
        .widget<Text>(find.text('Family & People'))
        .style!;
    expect(khmerStyle.fontSize, greaterThan(englishStyle.fontSize!));
    expect(
      khmerStyle.fontWeight!.index,
      greaterThan(englishStyle.fontWeight!.index),
    );
  });

  testWidgets('the welcome shows Khmer above English and runs with motion on', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(780, 1600); // a 390 wide phone
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeHero(
              name: 'Guest',
              signedIn: false,
              xp: 0,
              greeting: 'Good afternoon',
              greetingKm: 'ទិវាសួស្តី',
              onSignIn: () {},
              onOpenProfile: () {},
              onOpenRanking: () {},
            ),
          ),
        ),
      ),
    );
    // Play the entrance and a few seconds of the looping animations.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    final khmer = tester.getTopLeft(find.text('សូមស្វាគមន៍ ភ្ញៀវ'));
    final english = tester.getTopLeft(find.text('Welcome, Guest'));
    expect(khmer.dy, lessThan(english.dy));
    expect(find.text('ឆ្មា'), findsOneWidget); // the matching tiles
    expect(find.text('Cat'), findsOneWidget);
    expect(find.text('ចូលគណនី'), findsOneWidget);
    expect(find.bySemanticsLabel('Sign in'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one ad stays put and has no arrows', (tester) async {
    await _pumpAds(tester, [_first]);
    await tester.pump(const Duration(seconds: 20));

    expect(find.text('First promo'), findsOneWidget);
    expect(find.byTooltip('Next'), findsNothing);
  });

  testWidgets('several ads slide on their own', (tester) async {
    await _pumpAds(tester, [_first, _second]);
    expect(find.text('First promo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Second promo'), findsOneWidget);
    expect(find.text('First promo'), findsNothing);
  });

  testWidgets('sliding pauses while the player touches the banner', (
    tester,
  ) async {
    await _pumpAds(tester, [_first, _second]);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('First promo')),
    );
    await tester.pump(const Duration(seconds: 14));
    expect(find.text('First promo'), findsOneWidget);

    await gesture.up();
    await tester.pump(const Duration(seconds: 12));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Second promo'), findsOneWidget);
  });

  testWidgets('the arrows and dots move between ads', (tester) async {
    await _pumpAds(tester, [_first, _second]);

    await tester.tap(find.byTooltip('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Second promo'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('First promo'), findsOneWidget);
  });

  testWidgets('it keeps moving on, from the last ad back to the first', (
    tester,
  ) async {
    await _pumpAds(tester, [_first, _second]);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Second promo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('First promo'), findsOneWidget);
  });

  testWidgets('hovering the mouse over it does not stop it', (tester) async {
    await _pumpAds(tester, [_first, _second]);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(
      location: tester.getCenter(find.text('First promo')),
    );
    addTearDown(mouse.removePointer);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Second promo'), findsOneWidget);
  });

  testWidgets('reduced motion still changes ad, without the slide', (
    tester,
  ) async {
    reduceMotion(tester);
    await _pumpAds(tester, [_first, _second]);

    await tester.pump(const Duration(seconds: 5));

    expect(find.text('Second promo'), findsOneWidget);
    expect(find.text('First promo'), findsNothing);
  });

  testWidgets('an ad is labelled and shows Khmer above English', (
    tester,
  ) async {
    await _pumpAds(tester, [_first]);

    expect(find.text('Sponsored'), findsOneWidget);
    expect(find.text('ឧបត្ថម្ភ'), findsOneWidget);
    final khmer = tester.getTopLeft(find.text('ការផ្សាយទីមួយ'));
    final english = tester.getTopLeft(find.text('First promo'));
    expect(khmer.dy, lessThan(english.dy));
  });

  testWidgets('an ad without sponsor is labelled as a promotion', (
    tester,
  ) async {
    await _pumpAds(tester, [_second]);

    expect(find.text('Promotion'), findsOneWidget);
    expect(find.text('Sponsored'), findsNothing);
  });

  testWidgets('tapping the button reports the ad', (tester) async {
    HomeAd? tapped;
    await _pumpAds(tester, [_first], onTap: (ad) => tapped = ad);

    await tester.tap(find.text('View'));
    await tester.pump();

    expect(tapped?.id, 'a1');
  });

  test('an ad can be read from API / CMS json', () {
    final ad = HomeAd.fromJson({
      'id': 7,
      'title_km': 'ចំណងជើង',
      'title_en': 'Title',
      'cta_km': 'ទិញ',
      'cta_en': 'Buy',
      'image_url': 'https://example.com/a.png',
      'sponsored': true,
      'action': 'openLevels',
    });

    expect(ad.id, '7');
    expect(ad.titleEn, 'Title');
    expect(ad.sponsored, isTrue);
    expect(ad.action, HomeAdAction.openLevels);
    expect(ad.imageUrl, 'https://example.com/a.png');
  });
}
