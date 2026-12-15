class Profile {
  const Profile({
    required this.id,
    required this.name,
    required this.avatar,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String avatar;
  final DateTime createdAt;
}
