class UserProfile {
  const UserProfile({
    required this.name,
    required this.handle,
    this.badge = 'Premium',
  });

  const UserProfile.defaults()
    : name = 'João Nicolas',
      handle = '@JoaoNicolasFreitas',
      badge = 'Premium';

  final String name;
  final String handle;
  final String badge;

  UserProfile copyWith({String? name, String? handle, String? badge}) {
    final nextName = (name ?? this.name).trim();
    var nextHandle = (handle ?? this.handle).trim();
    if (nextHandle.isNotEmpty && !nextHandle.startsWith('@')) {
      nextHandle = '@$nextHandle';
    }
    return UserProfile(
      name: nextName.isEmpty ? 'João Nicolas' : nextName,
      handle: nextHandle.isEmpty ? '@JoaoNicolasFreitas' : nextHandle,
      badge: badge ?? this.badge,
    );
  }

  Map<String, Object?> toJson() => {
    'name': name,
    'handle': handle,
    'badge': badge,
  };

  factory UserProfile.fromJson(Map<Object?, Object?> json) {
    final rawName = (json['name'] as String?)?.trim() ?? '';
    var rawHandle = (json['handle'] as String?)?.trim() ?? '';
    if (rawHandle.isNotEmpty && !rawHandle.startsWith('@')) {
      rawHandle = '@$rawHandle';
    }
    final rawBadge = (json['badge'] as String?)?.trim() ?? '';
    return UserProfile(
      name: rawName.isEmpty ? 'João Nicolas' : rawName,
      handle: rawHandle.isEmpty ? '@JoaoNicolasFreitas' : rawHandle,
      badge: rawBadge.isEmpty ? 'Premium' : rawBadge,
    );
  }
}
