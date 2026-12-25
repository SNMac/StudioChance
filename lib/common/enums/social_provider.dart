/// 소셜 로그인 제공자. 계정 화면의 소셜 로그인 연동에 선언 순서대로 나온다
enum SocialProvider {
  google('google.com', 'Google'),
  apple('apple.com', 'Apple');

  const SocialProvider(this.id, this.displayName);

  /// Firebase Auth의 제공자 ID (`User.providerData`의 `providerId`)
  final String id;
  final String displayName;

  /// 제공자 ID 목록에서 앱이 지원하는 제공자만 고른다
  static List<SocialProvider> fromIds(Iterable<String> ids) =>
      values.where((provider) => ids.contains(provider.id)).toList();
}
