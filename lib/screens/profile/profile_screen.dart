import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pokedex_provider.dart';
import '../../providers/team_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/type_badge.dart';
import '../auth/login_screen.dart';
import '../team_builder/team_editor_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final teamProv = context.watch<TeamProvider>();
    final dex = context.watch<PokedexProvider>();
    final cs = Theme.of(context).colorScheme;

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hồ sơ Trainer')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: cs.primary.withValues(alpha: 0.14),
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 44,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Đăng nhập để đồng bộ hồ sơ',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sử dụng DummyJSON REST API (/auth/login & /auth/me) hoặc đăng ký tài khoản Trainer mới để lưu đội hình riêng.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: cs.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      );
                    },
                    icon: const Icon(Icons.login),
                    label: const Text('Đăng nhập / Đăng ký'),
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  child: SwitchListTile(
                    value: themeProv.isDark,
                    onChanged: (_) => themeProv.toggle(),
                    secondary: Icon(
                      themeProv.isDark ? Icons.dark_mode : Icons.light_mode,
                    ),
                    title: const Text('Giao diện tối (Dark Mode)'),
                    subtitle: const Text('Tối ưu màu sắc cho 18 hệ Pokémon'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final user = auth.user!;
    final favColor = AppConstants.typeColor(user.favoriteType);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hồ sơ Trainer'),
        actions: [
          IconButton(
            tooltip: 'Chỉnh sửa hồ sơ',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EditProfileScreen()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Banner hồ sơ
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  favColor.withValues(alpha: 0.85),
                  const Color(0xFF1E293B),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: Colors.white24,
                      backgroundImage: user.avatarUrl != null &&
                              user.avatarUrl!.isNotEmpty
                          ? NetworkImage(user.avatarUrl!)
                          : null,
                      child: (user.avatarUrl == null || user.avatarUrl!.isEmpty)
                          ? Text(
                              user.initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '@${user.username} · ${user.email}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black26,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  user.trainerTitle,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TypeBadge(type: user.favoriteType, compact: true),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  user.bio,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      user.isLocalAccount
                          ? Icons.phone_android
                          : Icons.cloud_done_outlined,
                      color: Colors.white70,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      user.isLocalAccount
                          ? 'Tài khoản cục bộ · Lưu trên thiết bị'
                          : 'Đã xác thực qua DummyJSON REST API',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Thống kê Trainer
          Row(
            children: [
              _StatChipCard(
                label: 'Đội hình',
                value: '${teamProv.teams.length}',
                icon: Icons.groups_rounded,
                color: cs.primary,
              ),
              const SizedBox(width: 10),
              _StatChipCard(
                label: 'Yêu thích',
                value: '${dex.favorites.length}',
                icon: Icons.favorite_rounded,
                color: const Color(0xFFFF5A5F),
              ),
              const SizedBox(width: 10),
              _StatChipCard(
                label: 'Clone Meta',
                value: '${teamProv.clonedCount}',
                icon: Icons.copy_all_rounded,
                color: const Color(0xFF10B981),
              ),
            ],
          ),
          const SizedBox(height: 18),

          const Text(
            'Đội hình gần đây',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (teamProv.teams.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Bạn chưa tạo đội hình nào.'),
              ),
            )
          else
            ...teamProv.teams.take(3).map(
                  (team) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: cs.primary.withValues(alpha: 0.14),
                        child: Text(
                          '${team.members.length}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: cs.primary,
                          ),
                        ),
                      ),
                      title: Text(
                        team.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${team.members.length}/6 Pokémon${team.isDefault ? ' · Mặc định' : ''}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TeamEditorScreen(teamId: team.id),
                          ),
                        );
                      },
                    ),
                  ),
                ),
          const SizedBox(height: 14),

          const Text(
            'Cài đặt & Tài khoản',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: themeProv.isDark,
                  onChanged: (_) => themeProv.toggle(),
                  secondary: Icon(
                    themeProv.isDark ? Icons.dark_mode : Icons.light_mode,
                  ),
                  title: const Text('Giao diện tối (Dark Mode)'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Chỉnh sửa hồ sơ Trainer'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: Color(0xFFEF4444),
                  ),
                  title: const Text(
                    'Đăng xuất',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    await auth.logout();
                    await teamProv.loadForUser('guest');
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChipCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatChipCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
