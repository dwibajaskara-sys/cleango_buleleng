class DemoAccount {
  const DemoAccount({
    required this.role,
    required this.email,
    required this.password,
  });

  final String role;
  final String email;
  final String password;
}

abstract final class DemoAccounts {
  static const pelanggan = DemoAccount(
    role: 'Pelanggan',
    email: String.fromEnvironment(
      'DEMO_PELANGGAN_EMAIL',
      defaultValue: 'demo.pelanggan@example.com',
    ),
    password: String.fromEnvironment(
      'DEMO_PELANGGAN_PASSWORD',
      defaultValue: 'GANTI_PASSWORD_PELANGGAN',
    ),
  );

  static const mitra = DemoAccount(
    role: 'Mitra terverifikasi',
    email: String.fromEnvironment(
      'DEMO_MITRA_EMAIL',
      defaultValue: 'demo.mitra@example.com',
    ),
    password: String.fromEnvironment(
      'DEMO_MITRA_PASSWORD',
      defaultValue: 'GANTI_PASSWORD_MITRA',
    ),
  );

  static const admin = DemoAccount(
    role: 'Admin',
    email: String.fromEnvironment(
      'DEMO_ADMIN_EMAIL',
      defaultValue: 'demo.admin@example.com',
    ),
    password: String.fromEnvironment(
      'DEMO_ADMIN_PASSWORD',
      defaultValue: 'GANTI_PASSWORD_ADMIN',
    ),
  );

  static const all = [pelanggan, mitra, admin];
}
