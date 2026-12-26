/// The Khmer text for Home, kept in one place. English comes from the data or
/// the widgets; every English line on Home has its Khmer here, shown above it.
abstract final class HomeText {
  // Greeting.
  static String greeting(DateTime time) {
    if (time.hour < 12) return 'អរុណសួស្តី';
    if (time.hour < 18) return 'ទិវាសួស្តី';
    return 'សាយណ្ហសួស្តី';
  }

  static const String welcome = 'សូមស្វាគមន៍';
  static const String guest = 'ភ្ញៀវ';
  static const String guestWelcome = 'សូមស្វាគមន៍ ភ្ញៀវ';
  static String welcomeBack(String name) => 'សូមស្វាគមន៍ $name';
  static const String guestIntro =
      'លេងជាភ្ញៀវ ឬចូលគណនី ដើម្បីរក្សាទុកដំណើរការរបស់អ្នក។';
  static const String signIn = 'ចូលគណនី';

  // Tiers.
  static const Map<String, String> _tiers = {
    'Beginner': 'អ្នកចាប់ផ្តើម',
    'Explorer': 'អ្នករុករក',
    'Learner': 'អ្នករៀន',
    'Scholar': 'អ្នកចេះដឹង',
    'Expert': 'អ្នកជំនាញ',
    'Master': 'អ្នកជំនាញកំពូល',
  };

  static String tier(String english) => _tiers[english] ?? english;
  static const String topTier = 'អ្នកឈានដល់កម្រិតខ្ពស់បំផុតហើយ';
  static String xpToNext(int xp, String nextEnglish) =>
      'សល់ $xp XP ទៀត ដើម្បីក្លាយជា${tier(nextEnglish)}';

  // Stats.
  static const String gamesPlayed = 'ចំនួនលេង';
  static const String bestScoreLabel = 'ពិន្ទុខ្ពស់បំផុត';
  static const String stars = 'ផ្កាយ';

  // Level cards.
  static const String startLearning = 'ចាប់ផ្តើមរៀន';
  static const String upNext = 'បន្ទាប់';
  static const String replay = 'លេងម្តងទៀត';
  static const String level = 'កម្រិត';
  static const String play = 'លេង';
  static const String locked = 'ជាប់សោ';
  static const String tiles = 'ក្បឿង';
  static const String minutes = 'នាទី';
  static const String best = 'ពិន្ទុល្អបំផុត';

  /// The Khmer for the card's small tag ("START", "UP NEXT" or "REPLAY").
  static String tag(String englishLabel) => switch (englishLabel) {
    'START' => startLearning,
    'REPLAY' => replay,
    _ => upNext,
  };

  static String difficulty(String english) =>
      switch (english.trim().toLowerCase()) {
        'medium' => 'មធ្យម',
        'hard' => 'លំបាក',
        _ => 'ងាយស្រួល',
      };

  // Sections.
  static const String yourJourney = 'ដំណើរសិក្សារបស់អ្នក';
  static const String seeAll = 'មើលទាំងអស់';

  // Level categories (the English name from the API -> Khmer).
  static const Map<String, String> _categories = {
    'family & people': 'គ្រួសារ និងមនុស្ស',
    'animals': 'សត្វ',
    'daily life': 'ជីវភាពប្រចាំថ្ងៃ',
    'nature & sky': 'ធម្មជាតិ និងមេឃ',
    'subscripts': 'ជើងព្យញ្ជនៈ',
    'master challenge': 'ការប្រកួតកំពូល',
  };

  /// The Khmer name of a category: our translation when we have one, else the
  /// Khmer that came with the level title, else null.
  static String? category(String english, String? fromApi) =>
      _categories[english.trim().toLowerCase()] ?? fromApi;

  // Rank.
  static const String leaderboard = 'តារាងចំណាត់ថ្នាក់';
  static const String seeTop = 'មើលអ្នកនាំមុខគេ';
  static const String seeStanding = 'មើលចំណាត់ថ្នាក់របស់អ្នក';
  static const String finishLevel = 'លេងចប់មួយកម្រិត ដើម្បីឡើងតារាង';
  static String points(String score) => '$score ពិន្ទុ';
  static const String notRankedYet = 'មិនទាន់មានចំណាត់ថ្នាក់';
  static String yourPlace(int place, int players) =>
      'អ្នកនៅលេខ $place ក្នុងចំណោម $players នាក់';

  // Placeholders and prompts.
  static const String couldNotLoadLevels = 'មិនអាចផ្ទុកកម្រិតបានទេ';
  static const String checkConnection =
      'សូមពិនិត្យការតភ្ជាប់ ហើយព្យាយាមម្តងទៀត។';
  static const String tryAgain = 'ព្យាយាមម្តងទៀត';
  static String unlockFirst(int level) =>
      'បញ្ចប់កម្រិត $level ជាមុនសិន ដើម្បីដោះសោ!';

  // Ads.
  static const String sponsored = 'ឧបត្ថម្ភ';
  static const String promotion = 'ផ្សព្វផ្សាយ';
}
