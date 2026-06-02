// YakuDetailVC.m — full yaku detail with animated tile reveal + AI explain

#import "YakuDetailVC.h"
#import "MJTheme.h"
#import "MJVault.h"
#import "MJTileView.h"
#import "MJPopup.h"

// ─── Step-by-step animation engine ──────────────────────────────────────────

typedef NS_ENUM(NSInteger, DemoStep) {
    DemoStepDraw = 0,
    DemoStepMeld,
    DemoStepTenpai,
    DemoStepWin,
    DemoStepHighlight,
    DemoStepCount,
};

@interface DemoEngine : NSObject
@property (nonatomic) DemoStep step;
@property (nonatomic, strong) NSArray<MJTile *> *tiles;
@property (nonatomic, copy) void (^onStepChange)(DemoStep step, NSIndexSet *highlight);
- (void)next;
- (void)prev;
- (void)reset;
@end

@implementation DemoEngine

- (void)setTiles:(NSArray<MJTile *> *)tiles {
    _tiles = tiles;
    _step = DemoStepDraw;
}

- (void)next {
    if (_step < DemoStepCount - 1) { _step++; [self emit]; }
}
- (void)prev {
    if (_step > 0) { _step--; [self emit]; }
}
- (void)reset {
    _step = DemoStepDraw; [self emit];
}

- (void)emit {
    if (!_onStepChange) return;
    _onStepChange(_step, [self highlightForStep:_step]);
}

- (NSIndexSet *)highlightForStep:(DemoStep)step {
    if (step == DemoStepHighlight && _tiles.count >= 3) {
        NSMutableIndexSet *s = [NSMutableIndexSet indexSet];
        NSInteger last = _tiles.count - 1;
        [s addIndex:last]; [s addIndex:last-1]; [s addIndex:last-2];
        return s;
    }
    return [NSIndexSet indexSet];
}

@end

// ─── YakuDetailVC ────────────────────────────────────────────────────────────

@interface YakuDetailVC ()
@property (nonatomic, strong) MJYaku        *yaku;
@property (nonatomic, strong) UIScrollView  *scroll;
@property (nonatomic, strong) UIScrollView  *tileScroll;  // horizontal scroll for tile row
@property (nonatomic, strong) MJTileRowView *tileRow;
@property (nonatomic, strong) UILabel       *stepLabel;
@property (nonatomic, strong) UIButton      *favBtn;
@property (nonatomic, strong) DemoEngine    *engine;
@property (nonatomic, strong) NSTimer       *autoTimer;
// scroll subviews
@property (nonatomic, strong) UIView  *heroBox;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *romajiLabel;
@property (nonatomic, strong) UILabel *hanLabel;
@property (nonatomic, strong) UIView  *demoBox;
@property (nonatomic, strong) UIButton *prevBtn;
@property (nonatomic, strong) UIButton *nextBtn;
@property (nonatomic, strong) UIButton *autoBtn;
@property (nonatomic, strong) UILabel *descTitle;
@property (nonatomic, strong) UILabel *descLabel;
@property (nonatomic, strong) UILabel *condTitle;
@property (nonatomic, strong) UILabel *condLabel;
@property (nonatomic, strong) UIView  *mistakeBox;
@property (nonatomic, strong) UILabel *mistakeLabel;
@property (nonatomic, strong) UIButton *aiBtn;
@property (nonatomic, strong) UIView   *statusBar;
@property (nonatomic, strong) NSArray<UIButton *> *statusBtns;
@end

@implementation YakuDetailVC

- (instancetype)initWithYaku:(MJYaku *)yaku {
    self = [super init];
    _yaku = yaku;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MJDark;
    [self buildEngine];
    [self buildUI];
    [self populate];
}

- (void)buildEngine {
    _engine = [DemoEngine new];
    _engine.tiles = [MJTile tilesFromString:_yaku.exampleTiles];
    __weak typeof(self) ws = self;
    _engine.onStepChange = ^(DemoStep step, NSIndexSet *hl) {
        [ws onStep:step highlight:hl];
    };
}

- (void)buildUI {
    // Fixed nav bar (not in scroll)
    UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
    [back setTitle:@"← Back" forState:UIControlStateNormal];
    back.titleLabel.font = MJFontMedium(15);
    [back setTitleColor:MJPurple forState:UIControlStateNormal];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    back.tag = 300;
    [self.view addSubview:back];

    _favBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_favBtn setTitle:@"☆" forState:UIControlStateNormal];
    [_favBtn setTitle:@"★" forState:UIControlStateSelected];
    _favBtn.titleLabel.font = [UIFont systemFontOfSize:22];
    [_favBtn setTitleColor:MJIvoryDim forState:UIControlStateNormal];
    [_favBtn setTitleColor:MJPink forState:UIControlStateSelected];
    [_favBtn addTarget:self action:@selector(toggleFav) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_favBtn];

    // Scroll view for content
    _scroll = [UIScrollView new];
    _scroll.backgroundColor = MJDark;
    _scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:_scroll];

    // Hero box
    _heroBox = [UIView new];
    _heroBox.backgroundColor = MJDarkCard;
    _heroBox.layer.cornerRadius = 14;
    [_scroll addSubview:_heroBox];

    _nameLabel = [UILabel new];
    _nameLabel.font = MJFontBold(28);
    _nameLabel.textColor = MJIvory;
    _nameLabel.adjustsFontSizeToFitWidth = YES;
    _nameLabel.minimumScaleFactor = 0.7;
    [_heroBox addSubview:_nameLabel];

    _romajiLabel = [UILabel new];
    _romajiLabel.font = MJFont(15);
    _romajiLabel.textColor = MJIvoryDim;
    [_heroBox addSubview:_romajiLabel];

    _hanLabel = [UILabel new];
    _hanLabel.font = MJFontMedium(16);
    _hanLabel.textColor = MJPurple;
    _hanLabel.numberOfLines = 2;
    [_heroBox addSubview:_hanLabel];

    // Demo box (green table)
    _demoBox = [UIView new];
    _demoBox.backgroundColor = MJGreen;
    _demoBox.layer.cornerRadius = 12;
    _demoBox.clipsToBounds = YES;
    [_scroll addSubview:_demoBox];

    _tileScroll = [UIScrollView new];
    _tileScroll.showsHorizontalScrollIndicator = NO;
    _tileScroll.backgroundColor = UIColor.clearColor;
    [_demoBox addSubview:_tileScroll];

    _tileRow = [MJTileRowView new];
    [_tileScroll addSubview:_tileRow];

    _stepLabel = [UILabel new];
    _stepLabel.font = MJFontMedium(14);
    _stepLabel.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7];
    _stepLabel.textAlignment = NSTextAlignmentCenter;
    [_demoBox addSubview:_stepLabel];

    // Step controls
    _prevBtn = [self makeStepBtn:@"◀  Prev" tag:330];
    _nextBtn = [self makeStepBtn:@"Next  ▶" tag:331];
    _autoBtn = [self makeStepBtn:@"▶▶  Auto" tag:332];
    [_scroll addSubview:_prevBtn];
    [_scroll addSubview:_nextBtn];
    [_scroll addSubview:_autoBtn];

    // Description
    _descTitle = [UILabel new];
    _descTitle.text = @"DESCRIPTION";
    _descTitle.font = MJFontBold(13);
    _descTitle.textColor = MJPurple;
    [_scroll addSubview:_descTitle];

    _descLabel = [UILabel new];
    _descLabel.font = MJFont(16);
    _descLabel.textColor = MJIvoryDim;
    _descLabel.numberOfLines = 0;
    [_scroll addSubview:_descLabel];

    // Conditions
    _condTitle = [UILabel new];
    _condTitle.text = @"CONDITIONS";
    _condTitle.font = MJFontBold(13);
    _condTitle.textColor = MJPurple;
    [_scroll addSubview:_condTitle];

    _condLabel = [UILabel new];
    _condLabel.font = MJFont(15);
    _condLabel.textColor = MJIvory;
    _condLabel.numberOfLines = 0;
    [_scroll addSubview:_condLabel];

    // Mistake box
    _mistakeBox = [UIView new];
    _mistakeBox.backgroundColor = [MJPink colorWithAlphaComponent:0.08];
    _mistakeBox.layer.cornerRadius = 10;
    _mistakeBox.layer.borderColor  = [MJPink colorWithAlphaComponent:0.3].CGColor;
    _mistakeBox.layer.borderWidth  = 1;
    [_scroll addSubview:_mistakeBox];

    UILabel *mistakeIcon = [UILabel new];
    mistakeIcon.text = @"⚠️";
    mistakeIcon.font = [UIFont systemFontOfSize:15];
    mistakeIcon.tag = 371;
    [_mistakeBox addSubview:mistakeIcon];

    _mistakeLabel = [UILabel new];
    _mistakeLabel.font = MJFont(15);
    _mistakeLabel.textColor = [MJPink colorWithAlphaComponent:0.9];
    _mistakeLabel.numberOfLines = 0;
    [_mistakeBox addSubview:_mistakeLabel];

    // AI button
    _aiBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_aiBtn setTitle:@"✨  AI Explain" forState:UIControlStateNormal];
    _aiBtn.titleLabel.font = MJFontBold(15);
    [_aiBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _aiBtn.backgroundColor = MJPurple;
    _aiBtn.layer.cornerRadius = 12;
    [_aiBtn addTarget:self action:@selector(showAI) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:_aiBtn];

    // Learning status bar
    _statusBar = [UIView new];
    _statusBar.backgroundColor = MJDarkCard;
    _statusBar.layer.cornerRadius = 12;
    [_scroll addSubview:_statusBar];

    UILabel *statusTitle = [UILabel new];
    statusTitle.text = @"LEARNING STATUS";
    statusTitle.font = MJFontBold(13);
    statusTitle.textColor = MJPurple;
    statusTitle.tag = 380;
    [_statusBar addSubview:statusTitle];

    NSArray *statusLabels = @[@"New", @"Learning", @"Mastered"];
    NSMutableArray *btns = [NSMutableArray array];
    for (NSInteger i = 0; i < 3; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        [b setTitle:statusLabels[i] forState:UIControlStateNormal];
        b.titleLabel.font = MJFontMedium(16);
        b.layer.cornerRadius = 8;
        b.layer.borderWidth = 1;
        b.tag = 381 + i;
        [b addTarget:self action:@selector(statusTap:) forControlEvents:UIControlEventTouchUpInside];
        [_statusBar addSubview:b];
        [btns addObject:b];
    }
    _statusBtns = btns;
}

- (UIButton *)makeStepBtn:(NSString *)title tag:(NSInteger)tag {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = MJFontMedium(15);
    [b setTitleColor:MJPurple forState:UIControlStateNormal];
    b.backgroundColor = [MJPurple colorWithAlphaComponent:0.08];
    b.layer.cornerRadius = 10;
    b.tag = tag;
    [b addTarget:self action:@selector(stepTap:) forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (void)populate {
    _nameLabel.text   = _yaku.nameEN;
    _romajiLabel.text = _yaku.romaji.length
        ? [NSString stringWithFormat:@"%@ · %@", _yaku.romaji, _yaku.nameCN]
        : _yaku.nameCN;
    _hanLabel.text = _yaku.yakuman ? @"YAKUMAN ✦"
        : [NSString stringWithFormat:@"%ld han closed%@",
           (long)_yaku.hanClosed,
           _yaku.hanOpen >= 0
               ? [NSString stringWithFormat:@"  /  %ld han open", (long)_yaku.hanOpen]
               : @"  (closed only)"];
    if (_yaku.yakuman) _hanLabel.textColor = MJPink;
    else _hanLabel.textColor = MJPurple;

    _descLabel.text = _yaku.descEN;

    NSArray *conds = [NSJSONSerialization JSONObjectWithData:
                      [_yaku.conditions dataUsingEncoding:NSUTF8StringEncoding]
                                                    options:0 error:nil] ?: @[];
    NSMutableString *cs = [NSMutableString string];
    for (NSString *c in conds) [cs appendFormat:@"• %@\n", c];
    _condLabel.text = [cs stringByTrimmingCharactersInSet:[NSCharacterSet newlineCharacterSet]];

    _mistakeLabel.text = _yaku.commonMistake;
    _favBtn.selected   = [[MJVault shared] isFavorite:_yaku.yakuID];

    [self updateStatusButtons];
    [_tileRow setTiles:_engine.tiles size:MJTileSizeMedium];
    [_tileRow animateRevealWithDelay:0.2];
    _stepLabel.text = [self labelForStep:DemoStepDraw];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w   = self.view.bounds.size.width;
    CGFloat h   = self.view.bounds.size.height;
    CGFloat top = self.view.safeAreaInsets.top;
    CGFloat bot = self.view.safeAreaInsets.bottom;
    CGFloat pad = 16;
    CGFloat navH = 48;

    // Fixed nav
    UIButton *back = (UIButton *)[self.view viewWithTag:300];
    back.frame  = CGRectMake(pad, top + 10, 80, 28);
    _favBtn.frame = CGRectMake(w - 48, top + 8, 36, 32);

    // Scroll sits below nav bar
    _scroll.frame = CGRectMake(0, top + navH, w, h - top - navH);

    CGFloat cw = w - pad * 2; // content width
    CGFloat y  = 12;

    // Hero box
    CGSize romajiSz = [_romajiLabel sizeThatFits:CGSizeMake(cw - 24, 40)];
    CGSize hanSz    = [_hanLabel    sizeThatFits:CGSizeMake(cw - 24, 60)];
    CGFloat heroH   = 14 + 30 + 6 + romajiSz.height + 6 + hanSz.height + 14;
    _heroBox.frame  = CGRectMake(pad, y, cw, heroH);
    _nameLabel.frame   = CGRectMake(12, 14, cw - 24, 30);
    _romajiLabel.frame = CGRectMake(12, 14 + 30 + 6, cw - 24, romajiSz.height);
    _hanLabel.frame    = CGRectMake(12, 14 + 30 + 6 + romajiSz.height + 6, cw - 24, hanSz.height);
    y += heroH + 12;

    // Demo box — height = tile height + label + padding
    CGSize tileSize = [MJTileView sizeForTileSize:MJTileSizeMedium];
    CGFloat demoH   = tileSize.height + 16 + 22 + 12; // tiles + top pad + label + bottom pad
    _demoBox.frame  = CGRectMake(pad, y, cw, demoH);

    // Tile scroll fills demo box horizontally, tile row inside may be wider
    CGFloat tileScrollH = tileSize.height + 4; // a little breathing room
    _tileScroll.frame = CGRectMake(8, 10, cw - 16, tileScrollH);
    CGFloat tileRowW = _tileRow.bounds.size.width;
    if (tileRowW <= 0) tileRowW = cw - 16;
    _tileRow.frame = CGRectMake(0, 0, tileRowW, tileSize.height);
    _tileScroll.contentSize = CGSizeMake(MAX(tileRowW, cw - 16), tileScrollH);

    _stepLabel.frame = CGRectMake(0, demoH - 24, cw, 20);
    y += demoH + 10;

    // Step control buttons — 3 equal buttons in a row
    CGFloat btnH  = 38;
    CGFloat btnW  = (cw - 16) / 3;
    _prevBtn.frame = CGRectMake(pad,              y, btnW, btnH);
    _nextBtn.frame = CGRectMake(pad + btnW + 8,   y, btnW, btnH);
    _autoBtn.frame = CGRectMake(pad + (btnW+8)*2, y, btnW, btnH);
    y += btnH + 18;

    // Description
    _descTitle.frame = CGRectMake(pad, y, cw, 16);
    y += 22;
    CGSize descSz = [_descLabel sizeThatFits:CGSizeMake(cw, CGFLOAT_MAX)];
    _descLabel.frame = CGRectMake(pad, y, cw, descSz.height);
    y += descSz.height + 18;

    // Conditions
    _condTitle.frame = CGRectMake(pad, y, cw, 16);
    y += 22;
    CGSize condSz = [_condLabel sizeThatFits:CGSizeMake(cw, CGFLOAT_MAX)];
    _condLabel.frame = CGRectMake(pad, y, cw, condSz.height);
    y += condSz.height + 18;

    // Mistake box
    UILabel *mistakeIcon = (UILabel *)[_mistakeBox viewWithTag:371];
    CGSize mSz = [_mistakeLabel sizeThatFits:CGSizeMake(cw - 44, CGFLOAT_MAX)];
    CGFloat mH = MAX(mSz.height + 24, 44);
    _mistakeBox.frame    = CGRectMake(pad, y, cw, mH);
    mistakeIcon.frame    = CGRectMake(12, (mH - 20) / 2, 20, 20);
    _mistakeLabel.frame  = CGRectMake(38, 12, cw - 50, mSz.height);
    y += mH + 18;

    // AI button
    _aiBtn.frame = CGRectMake(pad, y, cw, 48);
    y += 48 + 12;

    // Learning status bar
    CGFloat statusH = 80;
    _statusBar.frame = CGRectMake(pad, y, cw, statusH);
    UILabel *statusTitle = (UILabel *)[_statusBar viewWithTag:380];
    statusTitle.frame = CGRectMake(12, 10, cw - 24, 16);
    CGFloat statusBtnW = (cw - 24 - 16) / 3;
    for (NSInteger i = 0; i < 3; i++) {
        _statusBtns[i].frame = CGRectMake(12 + i * (statusBtnW + 8), 34, statusBtnW, 34);
    }
    y += statusH + bot + 20;

    _scroll.contentSize = CGSizeMake(w, y);
}

// ─── Demo steps ──────────────────────────────────────────────────────────────

- (void)onStep:(DemoStep)step highlight:(NSIndexSet *)hl {
    _stepLabel.text = [self labelForStep:step];
    [_tileRow highlightTilesAtIndexes:hl];
    if (step == DemoStepWin) {
        [UIView animateWithDuration:0.25 animations:^{
            self->_tileRow.transform = CGAffineTransformMakeScale(1.06, 1.06);
        } completion:^(BOOL d) {
            [UIView animateWithDuration:0.15 animations:^{
                self->_tileRow.transform = CGAffineTransformIdentity;
            }];
        }];
    }
}

- (NSString *)labelForStep:(DemoStep)step {
    NSArray *labels = @[@"Draw tiles", @"Call / Meld", @"Tenpai — waiting", @"Win!", @"Highlight winning group"];
    return labels[MIN((NSInteger)step, (NSInteger)(DemoStepCount - 1))];
}

- (void)stepTap:(UIButton *)b {
    [_autoTimer invalidate]; _autoTimer = nil;
    if (b.tag == 330)      [_engine prev];
    else if (b.tag == 331) [_engine next];
    else {
        _autoTimer = [NSTimer scheduledTimerWithTimeInterval:1.2 target:self
                                                    selector:@selector(autoStep)
                                                    userInfo:nil repeats:YES];
    }
}

- (void)autoStep {
    if (_engine.step >= DemoStepCount - 1) {
        [_autoTimer invalidate]; _autoTimer = nil;
        [_engine reset];
    } else {
        [_engine next];
    }
}

- (void)toggleFav {
    [[MJVault shared] toggleFavorite:_yaku.yakuID];
    _favBtn.selected = [[MJVault shared] isFavorite:_yaku.yakuID];
    [UIView animateWithDuration:0.15 animations:^{ self->_favBtn.transform = CGAffineTransformMakeScale(1.3, 1.3); }
                     completion:^(BOOL d) {
        [UIView animateWithDuration:0.1 animations:^{ self->_favBtn.transform = CGAffineTransformIdentity; }];
    }];
}

- (void)showAI { [MJPopup showTitle:@"AI Explain" message:_yaku.aiExplain in:self]; }

- (void)updateStatusButtons {
    NSInteger current = [[MJVault shared] learningStatusForYaku:_yaku.yakuID];
    UIColor *colors[] = {MJIvoryDim, MJOrange, MJLime};
    for (NSInteger i = 0; i < 3; i++) {
        UIButton *b = _statusBtns[i];
        BOOL sel = (i == current);
        b.backgroundColor = sel ? [colors[i] colorWithAlphaComponent:0.12] : UIColor.clearColor;
        b.layer.borderColor = sel ? colors[i].CGColor : MJSeparator.CGColor;
        [b setTitleColor:sel ? colors[i] : MJIvoryDim forState:UIControlStateNormal];
    }
}

- (void)statusTap:(UIButton *)b {
    [[MJVault shared] setLearningStatus:b.tag - 381 forYaku:_yaku.yakuID];
    [UIView animateWithDuration:0.15 animations:^{ [self updateStatusButtons]; }];
}

- (void)goBack { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)dealloc { [_autoTimer invalidate]; }

@end
