import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'services/inquiry_service.dart';
import 'services/wishlist_controller.dart';
import 'screens/main_navigation.dart';

// Juan Paulo C. Urquia

final supabase = Supabase.instance.client;
final wishlistController = WishlistController(supabase);
final inquiryService = InquiryService(supabase);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://cfftvdxlfrjlhlqrbisr.supabase.co',
    anonKey: 'sb_publishable_9EeyzQMQlt64i5Q_kNUAPw_Y_rQIae6',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  Stream<AuthState> _safeAuthStateChanges() {
    return supabase.auth.onAuthStateChange.handleError((error, stackTrace) {
      if (error is AuthException &&
          error.message.toLowerCase().contains(
            'code verifier could not be found in local storage',
          )) {
        debugPrint(
          'Ignoring transient OAuth PKCE callback after hot restart: ${error.message}',
        );
        return;
      }
      debugPrint('Auth state stream error: $error');
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UGMAD Experience',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.themeData,
      home: StreamBuilder<AuthState>(
        stream: _safeAuthStateChanges(),
        builder: (context, snapshot) {
          final session =
              snapshot.data?.session ?? supabase.auth.currentSession;
          return session != null
              ? const MainNavigationScreen()
              : const LoginScreen();
        },
      ),
    );
  }
}

class AppColors {
  static const Color primary = Color(0xFFA03F28);
  static const Color primaryContainer = Color(0xFFC0573E);
  static const Color surface = Color(0xFFFBFBE2);
  static const Color surfaceContainerLow = Color(0xFFF5F5DC);
  static const Color surfaceContainerHighest = Color(0xFFE4E4CC);
  static const Color onSurface = Color(0xFF1B1D0E);
  static const Color outlineVariant = Color(0xFFDDC0BA);
  static const Color tertiary = Color(0xFF735C00);
  static const Color inputOutline = Color(0xFF8A726C);
}

class AppSpacing {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

class AppTheme {
  static final ThemeData themeData = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.surface,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      secondary: AppColors.tertiary,
      onSecondary: AppColors.onSurface,
      surface: AppColors.surface,
      onSurface: AppColors.onSurface,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: AppColors.inputOutline.withAlpha(
            51,
          ), // minimal outline as requested
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.0),
      ),
      hintStyle: TextStyle(
        color: AppColors.onSurface.withAlpha(102),
        fontFamily: 'sans-serif',
      ),
    ),
  );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  // Use your Google OAuth Web Client ID from Google Cloud Console.
  // Example: 1234567890-abc123def456.apps.googleusercontent.com
    static const String _googleWebClientIdPlaceholder =
      'REPLACE_WITH_YOUR_GOOGLE_WEB_CLIENT_ID';
  static const String _googleWebClientId =
      '758540661807-4i0f0hug9i3rep5i68j639h1nbdc2mbt.apps.googleusercontent.com';

  String _friendlyAuthError(String raw) {
    final normalized = raw.toLowerCase();
    if (normalized.contains('email not confirmed')) {
      return 'This account email is not confirmed yet. Confirm it from your inbox or mark the user as confirmed in Supabase Auth Users.';
    }
    if (normalized.contains('invalid login credentials')) {
      return 'Invalid email or password. Make sure you are using the exact email address for this account.';
    }
    if (normalized.contains('email provider is disabled')) {
      return 'Email/password login is disabled in Supabase. Enable the Email provider in Auth settings.';
    }
    return raw;
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      if (kIsWeb) {
        await supabase.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: Uri.base.origin,
          queryParams: const {'prompt': 'select_account'},
        );

        final session = supabase.auth.currentSession;
        if (session != null && mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (context) => const MainNavigationScreen(),
            ),
          );
        }
        return;
      }

      if (_googleWebClientId == _googleWebClientIdPlaceholder) {
        _showError(
          'Set _googleWebClientId in main.dart to your Google OAuth Web Client ID first.',
        );
        return;
      }

      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile'],
        serverClientId: _googleWebClientId,
      );

      // Clear any cached Google session so user can pick another account.
      try {
        await googleSignIn.disconnect();
      } catch (_) {
        await googleSignIn.signOut();
      }

      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        // User canceled account picker.
        return;
      }

      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      final accessToken = googleAuth.accessToken;

      if (idToken == null) {
        _showError(
          'Google Sign-In did not return an ID token. Verify Web Client ID and SHA-1 setup in Google Cloud.',
        );
        return;
      }

      await supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );

      final session = supabase.auth.currentSession;
      if (session != null && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const MainNavigationScreen(),
          ),
        );
        return;
      }

      if (mounted) {
        _showError(
          'Google sign-in did not create a session. Check the Google OAuth and Supabase provider setup.',
        );
      }
    } on AuthException catch (e) {
      if (mounted) _showError(e.message);
    } catch (e, stack) {
      debugPrint('Google sign-in error: $e\n$stack');
      if (mounted) _showError('Google sign-in failed: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signIn() async {
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter both email and password.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final session = response.session ?? supabase.auth.currentSession;

      if (session != null && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const MainNavigationScreen(),
          ),
        );
        return;
      }

      if (mounted) {
        _showError(
          'Sign-in did not create a session. If this account was created manually in Supabase, make sure the user is confirmed.',
        );
      }
    } on AuthException catch (e) {
      if (mounted) _showError(_friendlyAuthError(e.message));
    } catch (e) {
      if (mounted) _showError('An unexpected error occurred');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _signInAsGuest() {
    // By default, the account will have a "viewer" role simply by having no user authenticated.
    // The Dashboard uses supabase.auth.currentUser to conditionally block inserts.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const MainNavigationScreen()),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final double cardWidth = math.min(math.max(width - 48, 0), 400);

    return Scaffold(
      body: Stack(
        children: [
          // Background Color
          Positioned.fill(child: ColoredBox(color: AppColors.surface)),

          // Motif pattern overlay
          Positioned.fill(
            child: Opacity(
              opacity: 0.15, // make it subtle so it feels like paper
              child: CustomPaint(painter: MotifPainter(spacing: 50)),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: SizedBox(
                  width: cardWidth,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Top Small Box (from reference)
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Center(
                          child: Icon(
                            Icons.grid_goldenratio,
                            color: AppColors.primary,
                            size: 32,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // UGMAD Title
                      const Text(
                        'UGMAD',
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryContainer,
                          letterSpacing: 2.0,
                          shadows: [
                            Shadow(
                              color: AppColors.outlineVariant,
                              offset: Offset(0, 2),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'EXPERIENCE',
                        style: TextStyle(
                          fontFamily: 'sans-serif',
                          fontSize: 16,
                          letterSpacing: 6.0,
                          color: AppColors.onSurface,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      // Centerpiece Logo
                      SizedBox(
                        width: cardWidth,
                        height: cardWidth * 0.9,
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit
                                .contain, // Fits the whole logo inside the frame
                            errorBuilder: (_, _, _) => const Center(
                              child: Text(
                                'LOGO',
                                style: TextStyle(color: AppColors.primary),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.xl),

                      // Inputs
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          hintText: 'Email address',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(hintText: 'Password'),
                      ),

                      const SizedBox(height: AppSpacing.xs),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {},
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryContainer,
                          ),
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),

                      // Login Button
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.primary,
                              AppColors.primaryContainer,
                            ],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.onSurface.withAlpha(15),
                              blurRadius: 30,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _signIn,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'LOGIN',
                                  style: TextStyle(
                                    fontFamily: 'sans-serif',
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Google Login
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.outlineVariant,
                            width: 1,
                          ),
                          color: AppColors.surface,
                        ),
                        child: TextButton.icon(
                          onPressed: _isLoading ? null : _signInWithGoogle,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(
                            Icons.g_mobiledata,
                            color: AppColors.primary,
                            size: 28,
                          ),
                          label: const Text(
                            'CONTINUE WITH GOOGLE',
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.sm),

                      // Guest Mode
                      TextButton(
                        onPressed: _isLoading ? null : _signInAsGuest,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryContainer,
                        ),
                        child: const Text(
                          'CONTINUE AS GUEST (VIEWER)',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Sign Up Button
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.outlineVariant.withAlpha(
                              204,
                            ), // ghost border
                            width: 1,
                          ),
                        ),
                        child: TextButton(
                          onPressed: () {},
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'SIGN UP',
                            style: TextStyle(
                              fontFamily: 'sans-serif',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      const SizedBox(height: AppSpacing.lg),

                      // Footer text
                      Text(
                        'Discover authentic Bangsamoro &\nLumad crafts.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'serif',
                          fontStyle: FontStyle.italic,
                          fontSize: 16,
                          color: AppColors.onSurface.withAlpha(204),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.md),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _buildDot(true),
                          const SizedBox(width: 6),
                          _buildDot(false),
                          const SizedBox(width: 6),
                          _buildDot(false),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDot(bool isActive) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.outlineVariant
            : AppColors.outlineVariant.withAlpha(102),
        shape: BoxShape.circle,
      ),
    );
  }
}

class MotifPainter extends CustomPainter {
  MotifPainter({required this.spacing});

  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = AppColors.outlineVariant;

    final Path path = Path();

    // Draw a repeating diamond pattern
    for (double y = -spacing; y <= size.height + spacing; y += spacing) {
      for (double x = -spacing; x <= size.width + spacing; x += spacing) {
        path
          ..moveTo(x + spacing / 2, y)
          ..lineTo(x + spacing, y + spacing / 2)
          ..lineTo(x + spacing / 2, y + spacing)
          ..lineTo(x, y + spacing / 2)
          ..close();
      }
    }

    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant MotifPainter oldDelegate) {
    return oldDelegate.spacing != spacing;
  }
}
