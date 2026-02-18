class UserModel {
  final String id;
  final String name;
  final String desk;
  final String role; // 'employee' or 'staff'

  UserModel({
    required this.id,
    required this.name,
    required this.desk,
    required this.role,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'desk': desk,
      'role': role,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      desk: map['desk'] ?? '',
      role: map['role'] ?? 'employee',
    );
  }
}
