// MJTheme.h — colors, fonts, layout constants

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// ── Colors — Rainbow Light Theme ─────────────────────────────────────────────
// Table felt — bright emerald green (unchanged, it's a mahjong table)
#define MJGreen         [UIColor colorWithRed:0.07 green:0.55 blue:0.32 alpha:1]
#define MJGreenLight    [UIColor colorWithRed:0.06 green:0.74 blue:0.51 alpha:1]
// Primary accent — vivid amber/gold
#define MJGold          [UIColor colorWithRed:0.96 green:0.62 blue:0.04 alpha:1]
#define MJGoldDim       [UIColor colorWithRed:0.80 green:0.50 blue:0.10 alpha:1]
// Text — dark charcoal on light background
#define MJIvory         [UIColor colorWithRed:0.12 green:0.08 blue:0.18 alpha:1]
#define MJIvoryDim      [UIColor colorWithRed:0.42 green:0.38 blue:0.50 alpha:1]
// Backgrounds — light lavender base, white cards
#define MJDark          [UIColor colorWithRed:0.96 green:0.95 blue:1.00 alpha:1]
#define MJDarkCard      [UIColor colorWithRed:1.00 green:1.00 blue:1.00 alpha:1]
// Danger
#define MJRed           [UIColor colorWithRed:0.93 green:0.18 blue:0.35 alpha:1]
// Separator — subtle on light bg
#define MJSeparator     [UIColor colorWithRed:0.88 green:0.86 blue:0.94 alpha:1]

// ── Rainbow accent palette ────────────────────────────────────────────────────
#define MJPurple        [UIColor colorWithRed:0.55 green:0.36 blue:0.96 alpha:1]
#define MJPink          [UIColor colorWithRed:0.93 green:0.29 blue:0.60 alpha:1]
#define MJOrange        [UIColor colorWithRed:0.98 green:0.45 blue:0.09 alpha:1]
#define MJTeal          [UIColor colorWithRed:0.02 green:0.71 blue:0.83 alpha:1]
#define MJLime          [UIColor colorWithRed:0.13 green:0.77 blue:0.37 alpha:1]

// ── Fonts ────────────────────────────────────────────────────────────────────
static inline UIFont *MJFont(CGFloat size) {
    return [UIFont systemFontOfSize:size weight:UIFontWeightRegular];
}
static inline UIFont *MJFontBold(CGFloat size) {
    return [UIFont systemFontOfSize:size weight:UIFontWeightBold];
}
static inline UIFont *MJFontMedium(CGFloat size) {
    return [UIFont systemFontOfSize:size weight:UIFontWeightMedium];
}

// ── Layout ───────────────────────────────────────────────────────────────────
static inline CGFloat MJScale(void) {
    CGFloat w = [UIScreen mainScreen].bounds.size.width;
    return w / 390.0; // base: iPhone 14 width
}
static inline CGFloat MJS(CGFloat pt) { return pt * MJScale(); }

NS_ASSUME_NONNULL_END
