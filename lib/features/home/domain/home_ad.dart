/// What tapping an ad's button does inside the app.
enum HomeAdAction { none, signIn, openLevels, openRanking, openProfile }

/// One promotion in Home's carousel. Every text has a Khmer and an English
/// version. Build them from an ads API or an admin CMS with [HomeAd.fromJson].
class HomeAd {
  const HomeAd({
    required this.id,
    required this.titleKm,
    required this.titleEn,
    required this.ctaKm,
    required this.ctaEn,
    this.bodyKm,
    this.bodyEn,
    this.imageUrl,
    this.sponsored = false,
    this.action = HomeAdAction.none,
    this.url,
  });

  final String id;
  final String titleKm;
  final String titleEn;
  final String? bodyKm;
  final String? bodyEn;
  final String ctaKm;
  final String ctaEn;

  /// A promotional picture. Without one, the card shows an icon instead.
  final String? imageUrl;

  /// A paid placement: labelled "Sponsored". Otherwise it is labelled
  /// "Promotion" (the app promoting itself).
  final bool sponsored;

  /// An in-app destination for the button.
  final HomeAdAction action;

  /// An outside link, for [HomeDashboard.onAdTap] to open.
  final String? url;

  /// Reads an ad as an API or CMS would send it:
  /// `{id, title_km, title_en, body_km, body_en, cta_km, cta_en, image_url,
  /// sponsored, action, url}`.
  factory HomeAd.fromJson(Map<String, dynamic> json) {
    return HomeAd(
      id: '${json['id']}',
      titleKm: json['title_km'] as String? ?? '',
      titleEn: json['title_en'] as String? ?? '',
      bodyKm: json['body_km'] as String?,
      bodyEn: json['body_en'] as String?,
      ctaKm: json['cta_km'] as String? ?? 'ព័ត៌មានបន្ថែម',
      ctaEn: json['cta_en'] as String? ?? 'Learn more',
      imageUrl: json['image_url'] as String?,
      sponsored: json['sponsored'] as bool? ?? false,
      action: HomeAdAction.values.firstWhere(
        (a) => a.name == json['action'],
        orElse: () => HomeAdAction.none,
      ),
      url: json['url'] as String?,
    );
  }

  /// The app's own promotions, shown until an ads source is plugged in.
  static List<HomeAd> house({required bool signedIn}) => [
    if (!signedIn)
      const HomeAd(
        id: 'house-sign-in',
        titleKm: 'រក្សាទុកការរីកចម្រើនរបស់អ្នក',
        titleEn: 'Save your progress',
        ctaKm: 'ចូលគណនី',
        ctaEn: 'Sign in',
        action: HomeAdAction.signIn,
      ),
    const HomeAd(
      id: 'house-levels',
      titleKm: 'ជ្រើសរើសកម្រិតលេងរបស់អ្នក',
      titleEn: 'Pick a level to play',
      ctaKm: 'មើលកម្រិត',
      ctaEn: 'See levels',
      action: HomeAdAction.openLevels,
    ),
    const HomeAd(
      id: 'house-ranking',
      titleKm: 'ឡើងតារាងចំណាត់ថ្នាក់',
      titleEn: 'Climb the leaderboard',
      ctaKm: 'មើលតារាង',
      ctaEn: 'See ranking',
      action: HomeAdAction.openRanking,
    ),
  ];
}

/// Loads the ads to show, for example from an ads API or an admin CMS.
typedef AdsLoader = Future<List<HomeAd>> Function();
