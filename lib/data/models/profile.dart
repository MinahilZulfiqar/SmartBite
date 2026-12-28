/// One row from the profiles table. The email is not here, because it stays in
/// Supabase Auth only.
class Profile {
  const Profile({required this.fullName});

  factory Profile.fromJson(Map<String, dynamic> json) =>
      Profile(fullName: json['full_name'] as String);

  final String fullName;
}
