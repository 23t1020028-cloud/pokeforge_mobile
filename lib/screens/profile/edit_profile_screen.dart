import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstCtrl;
  late final TextEditingController _lastCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bioCtrl;
  late String _favoriteType;
  String? _avatarUrl;

  static final List<String> _presetAvatars = [
    AppConstants.pokemonArtworkUrl(25),
    AppConstants.pokemonArtworkUrl(6),
    AppConstants.pokemonArtworkUrl(149),
    AppConstants.pokemonArtworkUrl(445),
    AppConstants.pokemonArtworkUrl(727),
    AppConstants.pokemonArtworkUrl(1000),
  ];

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user!;
    _firstCtrl = TextEditingController(text: u.firstName);
    _lastCtrl = TextEditingController(text: u.lastName);
    _emailCtrl = TextEditingController(text: u.email);
    _titleCtrl = TextEditingController(text: u.trainerTitle);
    _bioCtrl = TextEditingController(text: u.bio);
    _favoriteType = u.favoriteType;
    _avatarUrl = u.avatarUrl;
  }

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _titleCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await context.read<AuthProvider>().updateProfile(
          firstName: _firstCtrl.text,
          lastName: _lastCtrl.text,
          email: _emailCtrl.text,
          trainerTitle: _titleCtrl.text,
          favoriteType: _favoriteType,
          bio: _bioCtrl.text,
          avatarUrl: _avatarUrl,
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã cập nhật hồ sơ Trainer.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chỉnh sửa hồ sơ')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Chọn Avatar Pokémon',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 68,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _presetAvatars.length,
                separatorBuilder: (c, i) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  final url = _presetAvatars[idx];
                  final selected = _avatarUrl == url;
                  return InkWell(
                    onTap: () => setState(() => _avatarUrl = url),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 28,
                        backgroundImage: NetworkImage(url),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _firstCtrl,
              decoration: const InputDecoration(labelText: 'Tên (First Name)'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Không để trống' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _lastCtrl,
              decoration: const InputDecoration(labelText: 'Họ (Last Name)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailCtrl,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (v) => (v == null || !v.contains('@'))
                  ? 'Email không hợp lệ'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Danh hiệu Trainer (vd: VGC Doubles Player)',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _favoriteType,
              decoration: const InputDecoration(labelText: 'Hệ yêu thích'),
              items: AppConstants.types
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(AppConstants.titleCase(t)),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _favoriteType = v);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bioCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Giới thiệu ngắn'),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_rounded),
              label: const Text('Lưu thay đổi'),
            ),
          ],
        ),
      ),
    );
  }
}
