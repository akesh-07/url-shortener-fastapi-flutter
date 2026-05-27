class LinkItem {
  const LinkItem({
    required this.code,
    required this.longUrl,
    required this.createdAt,
    required this.clickCount,
  });

  final String code;
  final String longUrl;
  final String createdAt;
  final int clickCount;

  factory LinkItem.fromJson(Map<String, dynamic> json) {
    return LinkItem(
      code: json['code'] as String,
      longUrl: json['long_url'] as String,
      createdAt: (json['created_at'] as String?) ?? '',
      clickCount: (json['click_count'] as int?) ?? 0,
    );
  }
}
