class Profile {
  const Profile({
    required this.id,
    required this.name,
    required this.avatar,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String avatar;
  final DateTime createdAt;
}
