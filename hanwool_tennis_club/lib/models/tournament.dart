import 'member.dart';

class Tournament {
  final int? id;
  final String name;
  final DateTime tournamentDate;
  final String? location; // New field for tournament location
  List<Member> participants;
  final bool isConfirmed;
  final bool matchesGenerated; // New field to indicate if matches have been generated
  final bool isEnded; // New field to indicate if the tournament has ended

  Tournament({
    this.id,
    required this.name,
    required this.tournamentDate,
    this.location,
    this.participants = const [],
    this.isConfirmed = false,
    this.matchesGenerated = false,
    this.isEnded = false, // Initialize new field
  });

  Tournament copyWith({
    int? id,
    String? name,
    DateTime? tournamentDate,
    String? location,
    List<Member>? participants,
    bool? isConfirmed,
    bool? matchesGenerated,
    bool? isEnded, // New field for copyWith
  }) {
    return Tournament(
      id: id ?? this.id,
      name: name ?? this.name,
      tournamentDate: tournamentDate ?? this.tournamentDate,
      location: location ?? this.location,
      participants: participants ?? this.participants,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      matchesGenerated: matchesGenerated ?? this.matchesGenerated,
      isEnded: isEnded ?? this.isEnded, // Copy new field
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'tournamentDate': tournamentDate.toIso8601String(),
      'location': location,
      'isConfirmed': isConfirmed ? 1 : 0,
      'matchesGenerated': matchesGenerated ? 1 : 0,
      'isEnded': isEnded ? 1 : 0, // Add new field to toMap
    };
  }

  static Tournament fromMap(Map<String, dynamic> map) {
    return Tournament(
      id: map['id'] as int?,
      name: map['name'] as String,
      tournamentDate: DateTime.parse(map['tournamentDate'] as String),
      location: map['location'] as String?,
      isConfirmed: (map['isConfirmed'] ?? 0) == 1,
      matchesGenerated: (map['matchesGenerated'] ?? 0) == 1,
      isEnded: (map['isEnded'] ?? 0) == 1, // Read new field from map
    );
  }
}
