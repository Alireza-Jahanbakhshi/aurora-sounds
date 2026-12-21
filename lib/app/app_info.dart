class AppInfo {
  static const String name = 'Aurora Sounds';
  static const String version = '1.1.3';
  static const String repoOwner = 'Alireza-Jahanbakhshi';
  static const String repoName = 'aurora-sounds';

  static String get repoUrl => 'https://github.com/$repoOwner/$repoName';
  static String get releasesUrl => '$repoUrl/releases';
  static String get latestReleaseApi =>
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';
}
