enum UserType { broker, ally, signWrangler, admin, adSalesRep, none }

UserType fromString(String? value) {
  return UserType.values.firstWhere(
    (e) => e.name == value,
    orElse: () => UserType.none,
  );
}
