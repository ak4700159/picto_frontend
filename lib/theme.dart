import 'package:flutter/material.dart';

/// 앱에서 쓰는 색. 화면마다 색을 새로 만들지 말고 여기에서 고른다.
abstract final class PictoColors {
  /// 메인 색. 버튼, 선택한 항목, 강조할 글자
  static const primary = Color(0xff7038ff);

  /// 메인 색을 연하게 깐 배경
  static const primaryTint = Color(0xffefe9ff);

  /// 제목과 본문
  static const ink = Color(0xff1b1726);

  /// 설명, 날짜처럼 덜 중요한 글자
  static const subInk = Color(0xff6f6a7d);

  /// 고르지 않은 아이콘. 글자에 쓰기에는 너무 연하다.
  static const faint = Color(0xffa8a3b5);

  /// 구분선과 테두리
  static const line = Color(0xffe9e6f0);

  /// 입력칸, 카드처럼 흰 배경과 구분되는 면
  static const surface = Color(0xfff6f4fb);

  /// 오류와 삭제
  static const error = Color(0xffd93a4a);
  static const errorTint = Color(0xfffdecee);
}

/// 모서리의 둥근 정도
abstract final class PictoRadius {
  static const small = BorderRadius.all(Radius.circular(10));
  static const medium = BorderRadius.all(Radius.circular(14));
  static const large = BorderRadius.all(Radius.circular(20));
  static const sheet = BorderRadius.vertical(top: Radius.circular(24));
}

/// 화면 좌우의 여백
const double pagePadding = 20;

abstract final class PictoThemeData {
  static const _font = "NotoSansKR";

  static ThemeData init() {
    final colorScheme = ColorScheme.fromSeed(seedColor: PictoColors.primary).copyWith(
      primary: PictoColors.primary,
      onPrimary: Colors.white,
      primaryContainer: PictoColors.primaryTint,
      onPrimaryContainer: PictoColors.primary,
      surface: Colors.white,
      onSurface: PictoColors.ink,
      onSurfaceVariant: PictoColors.subInk,
      surfaceContainerHighest: PictoColors.surface,
      surfaceTint: Colors.transparent,
      outline: PictoColors.faint,
      outlineVariant: PictoColors.line,
      error: PictoColors.error,
      onError: Colors.white,
    );
    final theme = ThemeData(
      colorScheme: colorScheme,
      fontFamily: _font,
      scaffoldBackgroundColor: Colors.white,
      textTheme: _textTheme,
    );

    const buttonSize = Size(64, 52);
    const buttonShape = RoundedRectangleBorder(borderRadius: PictoRadius.medium);
    final buttonText = _textTheme.labelLarge;

    return theme.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: PictoColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: _textTheme.titleMedium?.copyWith(fontSize: 18),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: buttonText,
          disabledBackgroundColor: PictoColors.line,
          disabledForegroundColor: PictoColors.subInk,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: buttonText,
          foregroundColor: PictoColors.ink,
          side: const BorderSide(color: PictoColors.line),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: _textTheme.labelLarge?.copyWith(fontSize: 14),
          foregroundColor: PictoColors.primary,
          shape: const RoundedRectangleBorder(borderRadius: PictoRadius.small),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: PictoColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: CircleBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PictoColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: _textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
        labelStyle: _textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
        floatingLabelStyle: _textTheme.bodyMedium?.copyWith(color: PictoColors.primary),
        errorStyle: _textTheme.bodySmall?.copyWith(color: PictoColors.error),
        errorMaxLines: 2,
        border: _inputBorder(Colors.transparent),
        enabledBorder: _inputBorder(Colors.transparent),
        disabledBorder: _inputBorder(Colors.transparent),
        focusedBorder: _inputBorder(PictoColors.primary),
        errorBorder: _inputBorder(PictoColors.error),
        focusedErrorBorder: _inputBorder(PictoColors.error),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: PictoRadius.large),
        titleTextStyle: _textTheme.titleLarge?.copyWith(fontSize: 18),
        contentTextStyle: _textTheme.bodyMedium?.copyWith(color: PictoColors.subInk),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: PictoRadius.sheet),
        clipBehavior: Clip.antiAlias,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        elevation: 6,
        shadowColor: const Color(0x401b1726),
        shape: const RoundedRectangleBorder(borderRadius: PictoRadius.medium),
        labelTextStyle: WidgetStatePropertyAll(_textTheme.bodyMedium),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: PictoColors.ink,
        contentTextStyle: _textTheme.bodyMedium?.copyWith(color: Colors.white),
        shape: const RoundedRectangleBorder(borderRadius: PictoRadius.medium),
        elevation: 4,
      ),
      tabBarTheme: TabBarThemeData(
        indicatorSize: TabBarIndicatorSize.tab,
        indicatorColor: PictoColors.primary,
        dividerColor: PictoColors.line,
        labelColor: PictoColors.primary,
        unselectedLabelColor: PictoColors.subInk,
        labelStyle: _textTheme.labelLarge,
        unselectedLabelStyle: _textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w500),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: PictoColors.surface,
        selectedColor: PictoColors.primary,
        checkmarkColor: Colors.white,
        labelStyle: _textTheme.labelMedium,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? PictoColors.primary : PictoColors.line),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: pagePadding, vertical: 2),
        iconColor: PictoColors.ink,
        titleTextStyle: _textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: _textTheme.bodySmall,
      ),
      dividerTheme: const DividerThemeData(color: PictoColors.line, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: PictoColors.primary),
    );
  }

  static InputBorder _inputBorder(Color color) => _InsideLabelBorder(
        borderRadius: PictoRadius.medium,
        borderSide: BorderSide(color: color, width: 1.5),
      );

  static TextStyle _style(
    double size,
    FontWeight weight, {
    double height = 1.4,
    Color color = PictoColors.ink,
  }) =>
      TextStyle(
        fontFamily: _font,
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color,
      );

  static final _textTheme = TextTheme(
    // 소개 화면처럼 큰 제목
    headlineMedium: _style(26, FontWeight.w700),
    // 화면과 창의 제목
    titleLarge: _style(20, FontWeight.w700),
    // 구역 제목
    titleMedium: _style(16, FontWeight.w700),
    // 카드, 목록의 이름
    titleSmall: _style(14, FontWeight.w600),
    bodyLarge: _style(15, FontWeight.w400, height: 1.5),
    bodyMedium: _style(14, FontWeight.w400, height: 1.5),
    // 날짜, 주소 같은 설명
    bodySmall: _style(12, FontWeight.w400, color: PictoColors.subInk),
    // 버튼
    labelLarge: _style(15, FontWeight.w700),
    labelMedium: _style(13, FontWeight.w500),
    labelSmall: _style(11, FontWeight.w500, color: PictoColors.subInk),
  );
}

/// 라벨이 테두리에 걸치지 않고 입력칸 안에 머무는 테두리
class _InsideLabelBorder extends OutlineInputBorder {
  const _InsideLabelBorder({super.borderSide, super.borderRadius});

  @override
  bool get isOutline => false;

  @override
  _InsideLabelBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) =>
      _InsideLabelBorder(
        borderSide: borderSide ?? this.borderSide,
        borderRadius: borderRadius ?? this.borderRadius,
      );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is _InsideLabelBorder
      ? _InsideLabelBorder(
          borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
          borderRadius: BorderRadius.lerp(a.borderRadius, borderRadius, t)!,
        )
      : super.lerpFrom(a, t);

  // 라벨 자리를 비우지 않고 테두리를 끝까지 그린다.
  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) =>
      super.paint(canvas, rect, textDirection: textDirection);
}
