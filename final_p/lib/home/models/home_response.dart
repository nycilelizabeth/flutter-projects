class HomeResponse {
  final bool success;
  final String apiVersion;
  final String generatedAt;
  final Festival festival;
  final bool userLoggedIn;
  final List<Block> blocks;

  HomeResponse({
    required this.success,
    required this.apiVersion,
    required this.generatedAt,
    required this.festival,
    required this.userLoggedIn,
    required this.blocks,
  });

  factory HomeResponse.fromJson(Map<String, dynamic> json) {
    return HomeResponse(
      success: json['success'] ?? false,
      apiVersion: json['api_version'] ?? '',
      generatedAt: json['generated_at'] ?? '',
      festival: Festival.fromJson(json['festival'] ?? {}),
      userLoggedIn: json['user_logged_in'] ?? false,
      blocks: (json['blocks'] as List<dynamic>?)
              ?.map((e) => Block.fromJson(e as Map<String, dynamic>))
              .toList() ?? [],
    );
  }
}

class Festival {
  final String code;
  final String stage;

  Festival({required this.code, required this.stage});

  factory Festival.fromJson(Map<String, dynamic> json) {
    return Festival(
      code: json['code'] ?? '',
      stage: json['stage'] ?? '',
    );
  }
}

class Block {
  final String key;
  final String? title;
  final String? subtitle;
  final Map<String, dynamic> data;

  Block({
    required this.key,
    this.title,
    this.subtitle,
    required this.data,
  });

  factory Block.fromJson(Map<String, dynamic> json) {
    return Block(
      key: json['key'] ?? '',
      title: json['title'],
      subtitle: json['subtitle'],
      data: json['data'] as Map<String, dynamic>? ?? {},
    );
  }
}
