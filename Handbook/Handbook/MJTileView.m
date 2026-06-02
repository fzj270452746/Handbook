// MJTileView.m

#import "MJTileView.h"
#import "MJTheme.h"

static CGFloat const kWidths[]  = {30, 44, 62};
static CGFloat const kHeights[] = {42, 62, 86};
static CGFloat const kFonts[]   = {13, 19, 26};
static CGFloat const kSubFonts[]= {9,  12, 17};

@interface MJTileView ()
@property (nonatomic, strong) UILabel *topLabel;
@property (nonatomic, strong) UILabel *suitLabel;
@property (nonatomic, strong) UIView  *gloss;
@end

@implementation MJTileView

+ (instancetype)viewWithTile:(nullable MJTile *)tile size:(MJTileSize)size {
    MJTileView *v = [MJTileView new];
    v.tileSize = size;
    v.tile = tile;
    return v;
}

+ (CGSize)sizeForTileSize:(MJTileSize)ts {
    return CGSizeMake(kWidths[ts], kHeights[ts]);
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    [self build];
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    [self build];
    return self;
}

- (void)build {
    self.layer.cornerRadius = 4;
    self.layer.masksToBounds = NO;
    self.layer.shadowColor  = [UIColor colorWithRed:0.55 green:0.36 blue:0.96 alpha:1].CGColor;
    self.layer.shadowOffset = CGSizeMake(0, 2);
    self.layer.shadowRadius = 3;
    self.layer.shadowOpacity = 0.25;

    _topLabel = [UILabel new];
    _topLabel.textAlignment = NSTextAlignmentCenter;
    _topLabel.adjustsFontSizeToFitWidth = YES;
    [self addSubview:_topLabel];

    _suitLabel = [UILabel new];
    _suitLabel.textAlignment = NSTextAlignmentCenter;
    _suitLabel.adjustsFontSizeToFitWidth = YES;
    [self addSubview:_suitLabel];

    _gloss = [UIView new];
    _gloss.userInteractionEnabled = NO;
    _gloss.layer.cornerRadius = 4;
    _gloss.layer.masksToBounds = YES;
    [self addSubview:_gloss];

    [self applyStyle];
}

- (void)setTile:(MJTile *)tile {
    _tile = tile;
    [self applyStyle];
}

- (void)setHighlighted:(BOOL)highlighted {
    _highlighted = highlighted;
    [self applyStyle];
}

- (void)setFaceDown:(BOOL)faceDown {
    _faceDown = faceDown;
    [self applyStyle];
}

- (void)setTileSize:(MJTileSize)tileSize {
    _tileSize = tileSize;
    CGSize s = [MJTileView sizeForTileSize:tileSize];
    self.frame = CGRectMake(self.frame.origin.x, self.frame.origin.y, s.width, s.height);
    [self applyStyle];
    [self setNeedsLayout];
}

- (void)applyStyle {
    if (_faceDown || !_tile) {
        self.backgroundColor = MJGreen;
        _topLabel.text = @"";
        _suitLabel.text = @"";
        _gloss.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.08];
        return;
    }

    UIColor *bg = _highlighted
        ? [UIColor colorWithRed:0.88 green:0.78 blue:1.00 alpha:1]  // light purple highlight
        : [UIColor colorWithRed:0.99 green:0.99 blue:1.00 alpha:1]; // near-white tile face
    self.backgroundColor = bg;

    CGFloat numFont  = kFonts[_tileSize];
    CGFloat suitFont = kSubFonts[_tileSize];

    UIColor *textColor = [UIColor colorWithRed:0.12 green:0.08 blue:0.18 alpha:1]; // deep purple-black
    if (_tile.suit == MJSuitHonor) {
        NSInteger n = _tile.number;
        if (n == 5) textColor = [UIColor colorWithRed:0.85 green:0.10 blue:0.25 alpha:1]; // Chun tile, vivid red
        else if (n == 6) textColor = [UIColor colorWithRed:0.07 green:0.55 blue:0.32 alpha:1]; // Hatsu tile, bright green
    }
    if (_tile.isRed) textColor = MJRed;

    _topLabel.font = MJFontBold(numFont);
    _topLabel.textColor = textColor;

    if (_tile.suit == MJSuitHonor) {
        _topLabel.text = @[@"",@"東",@"南",@"西",@"北",@"白",@"發",@"中"][_tile.number];
        _suitLabel.text = @"";
    } else {
        _topLabel.text = [NSString stringWithFormat:@"%ld", (long)_tile.number];
        _suitLabel.font = MJFont(suitFont);
        _suitLabel.textColor = [textColor colorWithAlphaComponent:0.7];
        _suitLabel.text = _tile.suitSymbol;
    }

    _gloss.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.18];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;

    if (_tile && _tile.suit == MJSuitHonor) {
        _topLabel.frame = self.bounds;
        _suitLabel.frame = CGRectZero;
    } else {
        _topLabel.frame  = CGRectMake(0, h * 0.08, w, h * 0.52);
        _suitLabel.frame = CGRectMake(0, h * 0.58, w, h * 0.34);
    }
    _gloss.frame = CGRectMake(0, 0, w, h * 0.45);
}

- (void)flipReveal {
    [UIView transitionWithView:self duration:0.35
                       options:UIViewAnimationOptionTransitionFlipFromLeft
                    animations:^{ self.faceDown = NO; }
                    completion:nil];
}

@end

// ─────────────────────────────────────────────────────────────────────────────

@interface MJTileRowView ()
@property (nonatomic, strong) NSArray<MJTileView *> *tileViews;
@end

@implementation MJTileRowView

- (void)setTiles:(NSArray<MJTile *> *)tiles size:(MJTileSize)ts {
    for (UIView *v in _tileViews) [v removeFromSuperview];

    NSMutableArray *views = [NSMutableArray arrayWithCapacity:tiles.count];
    CGFloat gap = ts == MJTileSizeSmall ? 2 : 3;
    CGFloat x = 0;
    CGSize sz = [MJTileView sizeForTileSize:ts];

    for (MJTile *t in tiles) {
        MJTileView *tv = [MJTileView viewWithTile:t size:ts];
        tv.frame = CGRectMake(x, 0, sz.width, sz.height);
        [self addSubview:tv];
        [views addObject:tv];
        x += sz.width + gap;
    }
    _tileViews = views;
    self.frame = CGRectMake(self.frame.origin.x, self.frame.origin.y,
                            MAX(x - gap, 0), sz.height);
}

- (void)highlightTilesAtIndexes:(NSIndexSet *)indexes {
    [_tileViews enumerateObjectsUsingBlock:^(MJTileView *tv, NSUInteger i, BOOL *stop) {
        tv.highlighted = [indexes containsIndex:i];
    }];
}

- (void)animateRevealWithDelay:(NSTimeInterval)delay {
    for (MJTileView *tv in _tileViews) tv.faceDown = YES;
    [_tileViews enumerateObjectsUsingBlock:^(MJTileView *tv, NSUInteger i, BOOL *stop) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((delay + i * 0.08) * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ [tv flipReveal]; });
    }];
}

@end
