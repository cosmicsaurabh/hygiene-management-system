class Janitor {
  final String id;
  final String name;
  final String zone;
  final String avatar;

  Janitor({
    required this.id,
    required this.name,
    required this.zone,
    required this.avatar,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'zone': zone,
        'avatar': avatar,
      };

  factory Janitor.fromMap(Map<String, dynamic> map) => Janitor(
        id: map['id'] as String,
        name: map['name'] as String,
        zone: map['zone'] as String,
        avatar: map['avatar'] as String,
      );
}
