enum UserType { agent, freelancer, admin, none }

UserType fromString(String? value) {
  return UserType.values.firstWhere(
    (e) => e.name == value,
    orElse: () => UserType.none,
  );
}
