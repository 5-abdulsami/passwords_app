class Password {
  int? id;
  String title;
  String username;
  String password;
  String folder;
  String createdAt;

  Password({
    this.id,
    required this.title,
    required this.username,
    required this.password,
    this.folder = 'General',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'username': username,
      'password': password,
      'folder': folder,
      'created_at': createdAt,
    };
  }

  factory Password.fromMap(Map<String, dynamic> map) {
    return Password(
      id: map['id'],
      title: map['title'] ?? '',
      username: map['username'] ?? '',
      password: map['password'] ?? '',
      folder: map['folder'] ?? 'General',
      createdAt: map['created_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  // To JSON for backup
  Map<String, dynamic> toJson() => toMap();

  // From JSON for restore
  factory Password.fromJson(Map<String, dynamic> json) => Password.fromMap(json);

  Password copyWith({
    int? id,
    String? title,
    String? username,
    String? password,
    String? folder,
    String? createdAt,
  }) {
    return Password(
      id: id ?? this.id,
      title: title ?? this.title,
      username: username ?? this.username,
      password: password ?? this.password,
      folder: folder ?? this.folder,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
