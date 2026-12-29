/// One row from the profiles table. The email is not here, because it stays in
/// Supabase Auth only.
class Profile {
  const Profile({required this.fullName, this.isAdmin = false});

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    fullName: json['full_name'] as String,
    isAdmin: json['role'] == 'admin',
  );

  final String fullName;

  /// Decides which screens we show. The database has its own check, so
  /// changing this in the app would not give anyone more access.
  final bool isAdmin;
}
