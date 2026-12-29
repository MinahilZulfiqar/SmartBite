import 'package:material_ui/material_ui.dart';

// All colours, spacing and text styles live in this one file.
// To change the look of the app, change it here and every screen updates.

/// Colours measured from the mockups in the FYP report (pages 59 to 63).
class AppColors {
  // Purple: the main colour of the app
  static const primary = Color(0xFF530096);
  static const primaryDark = Color(0xFF3A0068);
  static const primaryBright = Color(0xFF7008BC);
  static const primaryLight = Color(0xFFF4E2FD); // selected chips, soft buttons

  // Backgrounds and lines
  static const background = Color(0xFFF9F8FE);
  static const surface = Colors.white;
  static const border = Color(0xFFE6E3EA);

  // Text
  static const textDark = Color(0xFF17131C);
  static const textMuted = Color(0xFF625C6B);

  // Admin area
  static const adminNavy = Color(0xFF001530);
  static const adminBlue = Color(0xFF00306F);
  static const adminLight = Color(0xFFE8F0FC); // soft blue labels and icons

  // Meaning colours
  static const success = Color(0xFF00612A);
  static const successLight = Color(0xFFE6FDEE);
  static const warning = Color(0xFF8A5A00);
  static const warningLight = Color(0xFFFDF8E4);
  static const orangeLight = Color(0xFFFFE6CC); // price verification due
  static const danger = Color(0xFFB3202E);
  static const dangerLight = Color(0xFFFDE6EA);
  static const star = Color(0xFFD98614);
}

/// Fixed gaps, so the space between things is the same on every screen.
class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

/// Rounded corners.
class AppRadius {
  static const small = 10.0; // buttons, text fields
  static const medium = 16.0; // cards
  static const large = 24.0; // big panels
}

class AppTheme {
  /// Theme for guests and registered users.
  static final ThemeData user = _build(AppColors.primary);

  /// Theme for the admin screens. Same shapes, but navy instead of purple.
  /// The top bar is navy too, because we have no navy sidebar.
  static final ThemeData admin = _build(
    AppColors.adminNavy,
    softColor: AppColors.adminLight,
    barColor: AppColors.adminNavy,
    barTextColor: Colors.white,
  );

  /// The admin login is a little lighter than the other admin screens.
  static final ThemeData adminLogin = _build(
    AppColors.adminBlue,
    softColor: AppColors.adminLight,
  );

  // All themes share this method, so they can never drift apart.
  static ThemeData _build(
    Color mainColor, {
    Color softColor = AppColors.primaryLight,
    Color barColor = AppColors.background,
    Color barTextColor = AppColors.textDark,
  }) {
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.small),
    );
    const buttonText = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
    // 48 is the smallest height that is easy to tap with a finger.
    const buttonSize = Size(64, 48);

    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: mainColor,
        // fromSeed changes the shade a little, so we set our exact colours.
        primary: mainColor,
        onPrimary: Colors.white,
        surface: AppColors.surface,
        onSurface: AppColors.textDark,
        // Soft buttons (FilledButton.tonal), such as "Order Online"
        secondaryContainer: softColor,
        onSecondaryContainer: mainColor,
        error: AppColors.danger,
      ),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: _textTheme,
      appBarTheme: AppBarThemeData(
        backgroundColor: barColor,
        foregroundColor: barTextColor,
        scrolledUnderElevation: 0, // keeps the same colour while scrolling
        centerTitle: false,
        titleTextStyle: _textTheme.headlineMedium?.copyWith(
          color: barTextColor,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        height: 68,
        // The mockups colour the icon and label, without a shape behind them.
        indicatorColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: _tabColor(states, mainColor)),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            // A little tighter, so "AI Assistant" fits on small phones
            letterSpacing: -0.3,
            fontWeight: FontWeight.w600,
            color: _tabColor(states, mainColor),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: buttonText,
          side: BorderSide(color: mainColor),
        ),
      ),
      // White, like the cards. The default is grey.
      dialogTheme: const DialogThemeData(backgroundColor: AppColors.surface),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
      ),
      // Filter chips: purple with white text when selected
      chipTheme: ChipThemeData(
        color: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? mainColor
              : AppColors.surface,
        ),
        checkmarkColor: Colors.white,
        side: const BorderSide(color: AppColors.border),
        shape: buttonShape,
        labelStyle: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? Colors.white
                : AppColors.textDark,
          ),
        ),
      ),
      // Small links, such as "See all"
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: mainColor,
          textStyle: buttonText,
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
          borderSide: BorderSide(color: mainColor, width: 2),
        ),
        // Used when the field shows an error message
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
      ),
    );
  }

  /// The open tab uses the main colour, the other tabs are grey.
  static Color _tabColor(Set<WidgetState> states, Color mainColor) =>
      states.contains(WidgetState.selected) ? mainColor : AppColors.textMuted;

  static const _textTheme = TextTheme(
    // Big screen titles, such as "Explore restaurants"
    headlineMedium: TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w700,
      color: AppColors.textDark,
    ),
    // Section titles, such as "Special deals"
    titleLarge: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: AppColors.textDark,
    ),
    // Names on cards, such as a restaurant name
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.textDark,
    ),
    // Normal text
    bodyMedium: TextStyle(fontSize: 14, color: AppColors.textDark),
    // Small helper text, such as an address
    bodySmall: TextStyle(fontSize: 12, color: AppColors.textMuted),
  );
}
