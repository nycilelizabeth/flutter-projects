/// Holds all registration data across Step 1, 2, 3.
/// Only submitted to the API when the user reaches Step 3.
class RegistrationData {
  // Step 1
  String name;
  String email;
  String password;
  String phone;
  String city;
  String userType;
  List<String> languages;

  // Step 2 (optional)
  String ageGroup;
  List<String> interests;
  String heardFrom;
  String attendsWith;

  RegistrationData({
    this.name = '',
    this.email = '',
    this.password = '',
    this.phone = '',
    this.city = '',
    this.userType = 'student',
    this.languages = const [],
    this.ageGroup = '18_25',
    this.interests = const [],
    this.heardFrom = 'Social Media',
    this.attendsWith = 'friends',
  });
}