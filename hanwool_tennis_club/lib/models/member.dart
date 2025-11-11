class Member {
  final int? id;
  final String name;
  final String phoneNumber;
  final int age;
  final bool isSeed;

  Member({
    this.id,
    required this.name,
    required this.phoneNumber,
    required this.age,
    this.isSeed = false,
  });

  Member copyWith({
    int? id,
    String? name,
    String? phoneNumber,
    int? age,
    bool? isSeed,
  }) {
    return Member(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      age: age ?? this.age,
      isSeed: isSeed ?? this.isSeed,
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'phoneNumber': phoneNumber, 'age': age};
  }

  static Member fromMap(Map<String, dynamic> map) {
    return Member(
      id: map['id'],
      name: map['name'],
      phoneNumber: map['phoneNumber'],
      age: map['age'],
      isSeed: (map['isSeed'] ?? 0) == 1,
    );
  }
}
