import 'package:flutter/material.dart';
import '../main.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  bool _isSigningOut = false;

  String _avatarUrl = '';
  String _displayName = 'User';
  String _memberSince = 'Jan 2024';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() {
    final user = supabase.auth.currentUser;
    if (user != null) {
      final email = user.email ?? '';

      final metadata = user.userMetadata;
      String name = email.split('@').first;
      String avatarUrl = '';

      if (metadata != null) {
        if (metadata.containsKey('full_name')) {
          name = metadata['full_name'] as String;
        } else if (metadata.containsKey('name')) {
          name = metadata['name'] as String;
        }

        if (metadata.containsKey('avatar_url')) {
          avatarUrl = metadata['avatar_url'] as String;
        } else if (metadata.containsKey('picture')) {
          avatarUrl = metadata['picture'] as String;
        }
      }

      setState(() {
        _displayName = name;
        _avatarUrl = avatarUrl;
        _nameController.text = name;
        _emailController.text = email;
        _phoneController.text = '+63 917 123 4567';

        final createdAt = user.createdAt;
        final months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        final month =
            months[createdAt.substring(5, 7).toString() == '01'
                ? 0
                : int.parse(createdAt.substring(5, 7)) - 1];
        final year = createdAt.substring(0, 4);
        _memberSince = '$month $year';
      });
    }
  }

  Future<void> _handleSignOut() async {
    if (_isSigningOut) return;

    setState(() => _isSigningOut = true);
    try {
      await supabase.auth.signOut();

      // Keep a brief transition so users can see sign-out is processing.
      await Future<void>.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (Route<dynamic> route) => false,
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sign out failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text(
          'UGMAD',
          style: TextStyle(
            fontFamily: 'serif',
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface.withAlpha(230),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: AppColors.primary),
          onPressed: () {},
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppColors.primary),
            onPressed: () {},
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            _buildProfileImage(),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Text(
                _displayName,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                'Member since $_memberSince',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 14,
                  color: AppColors.onSurface.withAlpha(150),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _buildReadOnlyField('FULL NAME', _nameController),
            const SizedBox(height: AppSpacing.md),
            _buildReadOnlyField('EMAIL ADDRESS', _emailController),
            const SizedBox(height: AppSpacing.md),
            _buildReadOnlyField('PHONE NUMBER', _phoneController),
            const SizedBox(height: AppSpacing.xl),
            _buildSaveButton(),
            const SizedBox(height: AppSpacing.xl),
            _buildInteractiveCard(
              icon: Icons.shopping_bag,
              title: 'Order History',
              subtitle: 'View and track your purchases',
              onTap: () {},
            ),
            const SizedBox(height: AppSpacing.md),
            _buildInteractiveCard(
              icon: Icons.settings,
              title: 'Settings',
              subtitle: 'Preferences and security',
              onTap: () {},
            ),
            const SizedBox(height: AppSpacing.xl),
            Center(child: _buildSignOutButton()),
            const SizedBox(height: AppSpacing.xl),
            Center(
              child: Text(
                'UGMAD EXPERIENCE V2.4.0',
                style: TextStyle(
                  fontFamily: 'sans-serif',
                  fontSize: 11,
                  letterSpacing: 2,
                  color: AppColors.onSurface.withAlpha(100),
                ),
              ),
            ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
          if (_isSigningOut)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withAlpha(90),
                child: const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProfileImage() {
    return Center(
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: AppColors.onSurface.withAlpha(10),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: _avatarUrl.isNotEmpty
                  ? Image.network(
                      _avatarUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(
                          Icons.person,
                          size: 60,
                          color: AppColors.primaryContainer,
                        );
                      },
                    )
                  : const Icon(
                      Icons.person,
                      size: 60,
                      color: AppColors.primaryContainer,
                    ),
            ),
          ),
          Transform.translate(
            offset: const Offset(10, 10),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors
                    .primaryContainer, // Updated to match image deeper shade with white icon
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.surface,
                  width: 4,
                ), // Replicates border over image
              ),
              child: const Icon(
                Icons.camera_alt,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'sans-serif',
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: AppColors.onSurface.withAlpha(120),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  controller.text,
                  style: const TextStyle(
                    fontFamily: 'sans-serif',
                    fontSize: 16,
                    color: AppColors.onSurface,
                  ),
                ),
              ),
              Icon(Icons.edit, color: AppColors.outlineVariant, size: 20),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(50),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Changes saved successfully.')),
            );
          },
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'SAVE CHANGES',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'sans-serif',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInteractiveCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.outlineVariant.withAlpha(70),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 14,
                      color: AppColors.onSurface.withAlpha(180),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.outlineVariant),
          ],
        ),
      ),
    );
  }

  Widget _buildSignOutButton() {
    return TextButton.icon(
      onPressed: _isSigningOut ? null : _handleSignOut,
      icon: const Icon(Icons.logout, color: AppColors.primaryContainer),
      label: const Text(
        'SIGN OUT',
        style: TextStyle(
          fontFamily: 'sans-serif',
          fontSize: 14,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
          color: AppColors.primaryContainer,
        ),
      ),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
    );
  }
}
