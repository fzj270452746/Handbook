// TenpaiVC.m — interactive tenpai trainer with Free and Quiz modes

#import "TenpaiVC.h"
#import "MJTheme.h"
#import "MJTile.h"
#import "MJTileView.h"
#import "TenpaiEngine.h"
#import "MJVault.h"

// ─── Hand slot view ───────────────────────────────────────────────────────────

@interface HandSlotView : UIView
@property (nonatomic, strong) MJTile *tile;
@property (nonatomic, copy) void (^onRemove)(HandSlotView *);
- (void)updateSize:(CGSize)tileSize;
@end

@implementation HandSlotView {
    MJTileView *_tileView;
    UIButton   *_removeBtn;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    _tileView = [MJTileView viewWithTile:nil size:MJTileSizeSmall];
    [self addSubview:_tileView];

    _removeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_removeBtn setTitle:@"✕" forState:UIControlStateNormal];
    _removeBtn.titleLabel.font = [UIFont systemFontOfSize:9];
    [_removeBtn setTitleColor:MJIvoryDim forState:UIControlStateNormal];
    [_removeBtn addTarget:self action:@selector(remove) forControlEvents:UIControlEventTouchUpInside];
    _removeBtn.hidden = YES;
    [self addSubview:_removeBtn];
    return self;
}

- (void)updateSize:(CGSize)tileSize {
    _tileView.frame  = CGRectMake(0, 0, tileSize.width, tileSize.height);
    _removeBtn.frame = CGRectMake(0, tileSize.height, tileSize.width, 14);
    self.frame = CGRectMake(self.frame.origin.x, self.frame.origin.y,
                            tileSize.width, tileSize.height + 14);
}

- (void)setTile:(MJTile *)tile {
    _tile = tile;
    _tileView.tile = tile;
    _removeBtn.hidden = (tile == nil);
}

- (void)remove {
    if (_onRemove) _onRemove(self);
}

@end

// ─── Quiz tile button (selectable tile in answer picker) ──────────────────────

@interface QuizTileBtn : UIView
@property (nonatomic, strong) MJTile *tile;
@property (nonatomic) BOOL selected;
@property (nonatomic, copy) void (^onTap)(QuizTileBtn *);
@end

@implementation QuizTileBtn {
    MJTileView *_tv;
    UIView     *_ring;
}

- (instancetype)initWithTile:(MJTile *)tile {
    self = [super init];
    _tile = tile;
    _tv = [MJTileView viewWithTile:tile size:MJTileSizeSmall];
    [self addSubview:_tv];
    _ring = [UIView new];
    _ring.layer.cornerRadius = 4;
    _ring.layer.borderWidth  = 2;
    _ring.layer.borderColor  = MJPurple.CGColor;
    _ring.backgroundColor    = UIColor.clearColor;
    _ring.hidden = YES;
    [self addSubview:_ring];
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped)];
    [self addGestureRecognizer:tap];
    self.userInteractionEnabled = YES;
    return self;
}

- (void)setSelected:(BOOL)selected {
    _selected = selected;
    _ring.hidden = !selected;
    _tv.highlighted = selected;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGSize sz = [MJTileView sizeForTileSize:MJTileSizeSmall];
    _tv.frame   = CGRectMake(0, 0, sz.width, sz.height);
    _ring.frame = CGRectMake(-2, -2, sz.width + 4, sz.height + 4);
}

- (void)tapped {
    if (_onTap) _onTap(self);
}

@end

// ─── TenpaiVC ─────────────────────────────────────────────────────────────────

typedef NS_ENUM(NSInteger, TenpaiMode) {
    TenpaiModeFree = 0,
    TenpaiModeQuiz,
};

@interface TenpaiVC ()
// Mode
@property (nonatomic) TenpaiMode mode;
// Free mode
@property (nonatomic, strong) NSMutableArray<MJTile *>      *hand;
@property (nonatomic, strong) NSMutableArray<HandSlotView *> *slots;
@property (nonatomic, strong) UIScrollView  *handScroll;
@property (nonatomic, strong) UIView        *handArea;
@property (nonatomic, strong) UIScrollView  *waitScroll;
@property (nonatomic, strong) UIScrollView  *discardScroll;
@property (nonatomic, strong) UILabel       *shantenLabel;
@property (nonatomic, strong) UILabel       *resultLabel;
@property (nonatomic, strong) UIView        *resultBox;
@property (nonatomic, strong) UILabel       *waitTitle;
@property (nonatomic, strong) MJTileRowView *waitRow;
@property (nonatomic, strong) UILabel       *discardTitle;
@property (nonatomic, strong) MJTileRowView *discardRow;
@property (nonatomic, strong) UIButton      *clearBtn;
@property (nonatomic, strong) UIView        *pickerArea;
// Quiz mode
@property (nonatomic, strong) UIView        *quizContainer;
@property (nonatomic, strong) UILabel       *scoreLabel;
@property (nonatomic, strong) UISegmentedControl *diffSeg;
@property (nonatomic, strong) UIView        *quizHandArea;
@property (nonatomic, strong) MJTileRowView *quizHandRow;
@property (nonatomic, strong) UILabel       *quizPrompt;
@property (nonatomic, strong) UIView        *quizPickerArea;
@property (nonatomic, strong) NSMutableArray<QuizTileBtn *> *quizPickerBtns;
@property (nonatomic, strong) NSMutableSet<NSString *>      *selectedCodes;
@property (nonatomic, strong) UIButton      *submitBtn;
@property (nonatomic, strong) UIView        *quizResultBox;
@property (nonatomic, strong) UILabel       *quizResultLabel;
@property (nonatomic, strong) UIButton      *nextBtn;
// Quiz state
@property (nonatomic, strong) NSArray<MJTile *> *quizHand;
@property (nonatomic, strong) NSArray<MJTile *> *correctWaits;
@property (nonatomic) BOOL quizAnswered;
// Shared scroll
@property (nonatomic, strong) UIScrollView  *scroll;
@end

@implementation TenpaiVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MJDark;
    _hand  = [NSMutableArray array];
    _slots = [NSMutableArray array];
    _selectedCodes = [NSMutableSet set];
    _quizPickerBtns = [NSMutableArray array];
    _mode = TenpaiModeFree;
    [self buildUI];
}

- (void)buildUI {
    UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
    [back setTitle:@"← Back" forState:UIControlStateNormal];
    back.titleLabel.font = MJFontMedium(15);
    [back setTitleColor:MJPurple forState:UIControlStateNormal];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    back.tag = 400;
    [self.view addSubview:back];

    UILabel *title = [UILabel new];
    title.text = @"Tenpai Trainer";
    title.font = MJFontBold(20);
    title.textColor = MJIvory;
    title.textAlignment = NSTextAlignmentCenter;
    title.tag = 401;
    [self.view addSubview:title];

    UISegmentedControl *modeSeg = [[UISegmentedControl alloc] initWithItems:@[@"Free", @"Quiz"]];
    modeSeg.selectedSegmentIndex = 0;
    modeSeg.selectedSegmentTintColor = MJPurple;
    [modeSeg setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor]} forState:UIControlStateSelected];
    [modeSeg setTitleTextAttributes:@{NSForegroundColorAttributeName: MJIvory} forState:UIControlStateNormal];
    [modeSeg addTarget:self action:@selector(modeSwitched:) forControlEvents:UIControlEventValueChanged];
    modeSeg.tag = 402;
    [self.view addSubview:modeSeg];

    _scroll = [UIScrollView new];
    _scroll.backgroundColor = MJDark;
    _scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:_scroll];

    [self buildFreeUI];
    [self buildQuizUI];
    [self applyMode];
}

// ─── Free mode UI ─────────────────────────────────────────────────────────────

- (void)buildFreeUI {
    _handArea = [UIView new];
    _handArea.backgroundColor = MJGreen;
    _handArea.layer.cornerRadius = 14;
    [_scroll addSubview:_handArea];

    UILabel *handTitle = [UILabel new];
    handTitle.text = @"YOUR HAND  (tap a tile below to add)";
    handTitle.font = MJFontBold(12);
    handTitle.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.5];
    handTitle.tag = 410;
    [_handArea addSubview:handTitle];

    _handScroll = [UIScrollView new];
    _handScroll.showsHorizontalScrollIndicator = NO;
    _handScroll.backgroundColor = UIColor.clearColor;
    [_handArea addSubview:_handScroll];

    CGSize sz = [MJTileView sizeForTileSize:MJTileSizeSmall];
    for (NSInteger i = 0; i < 13; i++) {
        HandSlotView *slot = [[HandSlotView alloc] initWithFrame:CGRectZero];
        [slot updateSize:sz];
        slot.tile = nil;
        __weak typeof(self) ws = self;
        slot.onRemove = ^(HandSlotView *s) { [ws removeTileAtSlot:s]; };
        [_handScroll addSubview:slot];
        [_slots addObject:slot];
    }

    _resultBox = [UIView new];
    _resultBox.backgroundColor = MJDarkCard;
    _resultBox.layer.cornerRadius = 12;
    [_scroll addSubview:_resultBox];

    _shantenLabel = [UILabel new];
    _shantenLabel.font = MJFontBold(19);
    _shantenLabel.textColor = MJPurple;
    _shantenLabel.textAlignment = NSTextAlignmentCenter;
    _shantenLabel.text = @"Add tiles to analyze";
    [_resultBox addSubview:_shantenLabel];

    _resultLabel = [UILabel new];
    _resultLabel.font = MJFont(15);
    _resultLabel.textColor = MJIvoryDim;
    _resultLabel.textAlignment = NSTextAlignmentCenter;
    _resultLabel.numberOfLines = 2;
    [_resultBox addSubview:_resultLabel];

    _waitTitle = [UILabel new];
    _waitTitle.text = @"WINNING TILES";
    _waitTitle.font = MJFontBold(13);
    _waitTitle.textColor = MJPurple;
    [_scroll addSubview:_waitTitle];

    _waitScroll = [UIScrollView new];
    _waitScroll.showsHorizontalScrollIndicator = NO;
    _waitScroll.backgroundColor = UIColor.clearColor;
    [_scroll addSubview:_waitScroll];

    _waitRow = [MJTileRowView new];
    [_waitScroll addSubview:_waitRow];

    _discardTitle = [UILabel new];
    _discardTitle.text = @"BEST DISCARDS";
    _discardTitle.font = MJFontBold(13);
    _discardTitle.textColor = MJOrange;
    [_scroll addSubview:_discardTitle];

    _discardScroll = [UIScrollView new];
    _discardScroll.showsHorizontalScrollIndicator = NO;
    _discardScroll.backgroundColor = UIColor.clearColor;
    [_scroll addSubview:_discardScroll];

    _discardRow = [MJTileRowView new];
    [_discardScroll addSubview:_discardRow];

    _clearBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_clearBtn setTitle:@"Clear Hand" forState:UIControlStateNormal];
    _clearBtn.titleLabel.font = MJFontMedium(16);
    [_clearBtn setTitleColor:MJPink forState:UIControlStateNormal];
    _clearBtn.backgroundColor = [MJPink colorWithAlphaComponent:0.08];
    _clearBtn.layer.cornerRadius = 10;
    [_clearBtn addTarget:self action:@selector(clearHand) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:_clearBtn];

    [self buildPicker];
}

- (void)buildPicker {
    _pickerArea = [UIView new];
    _pickerArea.backgroundColor = MJDarkCard;
    _pickerArea.layer.cornerRadius = 14;
    [_scroll addSubview:_pickerArea];

    UILabel *pickerTitle = [UILabel new];
    pickerTitle.text = @"TAP TO ADD";
    pickerTitle.font = MJFontBold(12);
    pickerTitle.textColor = MJPurple;
    pickerTitle.tag = 450;
    [_pickerArea addSubview:pickerTitle];

    NSArray *suits  = @[@(MJSuitMan), @(MJSuitPin), @(MJSuitSou), @(MJSuitHonor)];
    NSArray *counts = @[@9, @9, @9, @7];
    NSInteger tag = 460;
    for (NSInteger s = 0; s < 4; s++) {
        MJSuit suit = [suits[s] integerValue];
        NSInteger cnt = [counts[s] integerValue];
        for (NSInteger n = 1; n <= cnt; n++) {
            MJTile *t = [MJTile tileWithSuit:suit number:n];
            MJTileView *tv = [MJTileView viewWithTile:t size:MJTileSizeSmall];
            tv.tag = tag++;
            tv.userInteractionEnabled = YES;
            UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc]
                                           initWithTarget:self action:@selector(pickerTap:)];
            [tv addGestureRecognizer:tap];
            [_pickerArea addSubview:tv];
        }
    }
}

// ─── Quiz mode UI ─────────────────────────────────────────────────────────────

- (void)buildQuizUI {
    _quizContainer = [UIView new];
    [_scroll addSubview:_quizContainer];

    // Score row
    _scoreLabel = [UILabel new];
    _scoreLabel.font = MJFontBold(16);
    _scoreLabel.textColor = MJIvory;
    _scoreLabel.textAlignment = NSTextAlignmentCenter;
    [_quizContainer addSubview:_scoreLabel];

    // Difficulty
    _diffSeg = [[UISegmentedControl alloc] initWithItems:@[@"Easy", @"Medium", @"Hard"]];
    _diffSeg.selectedSegmentIndex = 0;
    _diffSeg.selectedSegmentTintColor = MJTeal;
    [_diffSeg setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor]} forState:UIControlStateSelected];
    [_diffSeg setTitleTextAttributes:@{NSForegroundColorAttributeName: MJIvory} forState:UIControlStateNormal];
    [_diffSeg addTarget:self action:@selector(diffChanged) forControlEvents:UIControlEventValueChanged];
    [_quizContainer addSubview:_diffSeg];

    // Hand display (green table)
    _quizHandArea = [UIView new];
    _quizHandArea.backgroundColor = MJGreen;
    _quizHandArea.layer.cornerRadius = 14;
    [_quizContainer addSubview:_quizHandArea];

    UILabel *handLbl = [UILabel new];
    handLbl.text = @"HAND";
    handLbl.font = MJFontBold(12);
    handLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.5];
    handLbl.tag = 500;
    [_quizHandArea addSubview:handLbl];

    _quizHandRow = [MJTileRowView new];
    [_quizHandArea addSubview:_quizHandRow];

    // Prompt
    _quizPrompt = [UILabel new];
    _quizPrompt.text = @"Which tiles complete this hand?";
    _quizPrompt.font = MJFontMedium(16);
    _quizPrompt.textColor = MJIvory;
    _quizPrompt.textAlignment = NSTextAlignmentCenter;
    [_quizContainer addSubview:_quizPrompt];

    // Answer picker area
    _quizPickerArea = [UIView new];
    _quizPickerArea.backgroundColor = MJDarkCard;
    _quizPickerArea.layer.cornerRadius = 14;
    [_quizContainer addSubview:_quizPickerArea];

    UILabel *pickLbl = [UILabel new];
    pickLbl.text = @"TAP TO SELECT WAITS";
    pickLbl.font = MJFontBold(12);
    pickLbl.textColor = MJPurple;
    pickLbl.tag = 501;
    [_quizPickerArea addSubview:pickLbl];

    // Submit button
    _submitBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_submitBtn setTitle:@"Submit Answer" forState:UIControlStateNormal];
    _submitBtn.titleLabel.font = MJFontBold(16);
    [_submitBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _submitBtn.backgroundColor = MJPurple;
    _submitBtn.layer.cornerRadius = 12;
    [_submitBtn addTarget:self action:@selector(submitAnswer) forControlEvents:UIControlEventTouchUpInside];
    [_quizContainer addSubview:_submitBtn];

    // Result box
    _quizResultBox = [UIView new];
    _quizResultBox.backgroundColor = MJDarkCard;
    _quizResultBox.layer.cornerRadius = 12;
    _quizResultBox.hidden = YES;
    [_quizContainer addSubview:_quizResultBox];

    _quizResultLabel = [UILabel new];
    _quizResultLabel.font = MJFontMedium(15);
    _quizResultLabel.textColor = MJIvory;
    _quizResultLabel.numberOfLines = 0;
    _quizResultLabel.textAlignment = NSTextAlignmentCenter;
    [_quizResultBox addSubview:_quizResultLabel];

    // Next button
    _nextBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_nextBtn setTitle:@"Next Question  →" forState:UIControlStateNormal];
    _nextBtn.titleLabel.font = MJFontBold(16);
    [_nextBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _nextBtn.backgroundColor = MJTeal;
    _nextBtn.layer.cornerRadius = 12;
    _nextBtn.hidden = YES;
    [_nextBtn addTarget:self action:@selector(nextQuestion) forControlEvents:UIControlEventTouchUpInside];
    [_quizContainer addSubview:_nextBtn];
}


// ─── Mode switching ───────────────────────────────────────────────────────────

- (void)modeSwitched:(UISegmentedControl *)seg {
    _mode = (TenpaiMode)seg.selectedSegmentIndex;
    [self applyMode];
    if (_mode == TenpaiModeQuiz) [self startNewQuestion];
}

- (void)applyMode {
    BOOL isFree = (_mode == TenpaiModeFree);
    _handArea.hidden    = !isFree;
    _resultBox.hidden   = !isFree;
    _waitTitle.hidden   = !isFree;
    _waitScroll.hidden  = !isFree;
    _discardTitle.hidden  = !isFree;
    _discardScroll.hidden = !isFree;
    _clearBtn.hidden    = !isFree;
    _pickerArea.hidden  = !isFree;
    _quizContainer.hidden = isFree;
    [self.view setNeedsLayout];
}

// ─── Layout ───────────────────────────────────────────────────────────────────

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w   = self.view.bounds.size.width;
    CGFloat h   = self.view.bounds.size.height;
    CGFloat top = self.view.safeAreaInsets.top;
    CGFloat bot = self.view.safeAreaInsets.bottom;
    CGFloat pad = 14;
    CGFloat navH = 88; // nav + mode seg

    UIButton *back  = (UIButton *)[self.view viewWithTag:400];
    UILabel  *title = (UILabel  *)[self.view viewWithTag:401];
    UISegmentedControl *modeSeg = (UISegmentedControl *)[self.view viewWithTag:402];
    back.frame    = CGRectMake(pad, top + 10, 80, 28);
    title.frame   = CGRectMake(0, top + 12, w, 24);
    modeSeg.frame = CGRectMake(pad + 60, top + 44, w - pad*2 - 120, 32);

    _scroll.frame = CGRectMake(0, top + navH, w, h - top - navH);

    CGFloat cw = w - pad * 2;
    CGFloat y  = 12;

    if (_mode == TenpaiModeFree) {
        y = [self layoutFree:cw y:y pad:pad bot:bot];
    } else {
        y = [self layoutQuiz:cw y:y pad:pad bot:bot];
    }
    _scroll.contentSize = CGSizeMake(w, y);
}

- (CGFloat)layoutFree:(CGFloat)cw y:(CGFloat)y pad:(CGFloat)pad bot:(CGFloat)bot {
    CGSize sz   = [MJTileView sizeForTileSize:MJTileSizeSmall];
    CGFloat slotGap = 3;
    CGFloat slotW   = sz.width + slotGap;
    CGFloat totalSlotsW = slotW * 13 - slotGap;
    CGFloat handH = sz.height + 14 + 28;

    _handArea.frame = CGRectMake(pad, y, cw, handH);
    UILabel *handTitle = (UILabel *)[_handArea viewWithTag:410];
    handTitle.frame = CGRectMake(10, 6, cw - 20, 14);
    _handScroll.frame = CGRectMake(8, 22, cw - 16, sz.height + 14);
    _handScroll.contentSize = CGSizeMake(totalSlotsW, sz.height + 14);
    for (NSInteger i = 0; i < 13; i++) {
        HandSlotView *slot = _slots[i];
        [slot updateSize:sz];
        slot.frame = CGRectMake(i * slotW, 0, sz.width, sz.height + 14);
    }
    y += handH + 12;

    _resultBox.frame = CGRectMake(pad, y, cw, 76);
    _shantenLabel.frame = CGRectMake(10, 10, cw - 20, 28);
    _resultLabel.frame  = CGRectMake(10, 40, cw - 20, 30);
    y += 76 + 12;

    CGFloat rowH = sz.height + 4;
    _waitTitle.frame = CGRectMake(pad, y, cw, 16); y += 20;
    _waitScroll.frame = CGRectMake(pad, y, cw, rowH);
    _waitRow.frame = CGRectMake(0, 0, _waitRow.bounds.size.width, sz.height);
    _waitScroll.contentSize = CGSizeMake(MAX(_waitRow.bounds.size.width, cw), rowH);
    y += rowH + 12;

    _discardTitle.frame = CGRectMake(pad, y, cw, 16); y += 20;
    _discardScroll.frame = CGRectMake(pad, y, cw, rowH);
    _discardRow.frame = CGRectMake(0, 0, _discardRow.bounds.size.width, sz.height);
    _discardScroll.contentSize = CGSizeMake(MAX(_discardRow.bounds.size.width, cw), rowH);
    y += rowH + 12;

    _clearBtn.frame = CGRectMake(pad, y, cw, 38); y += 50;

    CGFloat pickerH = [self layoutPicker:cw];
    _pickerArea.frame = CGRectMake(pad, y, cw, pickerH);
    y += pickerH + bot + 16;
    return y;
}

- (CGFloat)layoutPicker:(CGFloat)containerW {
    UILabel *pickerTitle = (UILabel *)[_pickerArea viewWithTag:450];
    pickerTitle.frame = CGRectMake(10, 8, containerW - 20, 14);
    CGSize sz  = [MJTileView sizeForTileSize:MJTileSizeSmall];
    CGFloat gap = 3;
    CGFloat x = 8, y = 26;
    NSInteger tag = 460;
    NSArray *suitCounts = @[@9, @9, @9, @7];
    for (NSInteger s = 0; s < 4; s++) {
        NSInteger cnt = [suitCounts[s] integerValue];
        for (NSInteger n = 0; n < cnt; n++) {
            UIView *tv = [_pickerArea viewWithTag:tag++];
            if (x + sz.width > containerW - 8) { x = 8; y += sz.height + gap; }
            tv.frame = CGRectMake(x, y, sz.width, sz.height);
            x += sz.width + gap;
        }
        x = 8; y += sz.height + 10;
    }
    return y + 8;
}

- (CGFloat)layoutQuiz:(CGFloat)cw y:(CGFloat)y pad:(CGFloat)pad bot:(CGFloat)bot {
    _quizContainer.frame = CGRectMake(pad, y, cw, 2000); // sized below

    CGFloat qy = 0;
    _scoreLabel.frame = CGRectMake(0, qy, cw, 22); qy += 28;
    _diffSeg.frame    = CGRectMake(0, qy, cw, 30); qy += 40;

    // Hand area
    CGSize sz = [MJTileView sizeForTileSize:MJTileSizeSmall];
    CGFloat handH = sz.height + 28;
    _quizHandArea.frame = CGRectMake(0, qy, cw, handH);
    UILabel *handLbl = (UILabel *)[_quizHandArea viewWithTag:500];
    handLbl.frame = CGRectMake(10, 6, cw - 20, 14);
    CGFloat rowW = _quizHandRow.bounds.size.width;
    if (rowW <= 0) rowW = cw - 16;
    _quizHandRow.frame = CGRectMake((cw - rowW) / 2, 20, rowW, sz.height);
    qy += handH + 12;

    _quizPrompt.frame = CGRectMake(0, qy, cw, 22); qy += 30;

    // Picker area
    CGFloat pickerH = [self layoutQuizPicker:cw];
    _quizPickerArea.frame = CGRectMake(0, qy, cw, pickerH); qy += pickerH + 12;

    _submitBtn.frame = CGRectMake(0, qy, cw, 48); qy += 60;

    if (!_quizResultBox.hidden) {
        CGSize rSz = [_quizResultLabel sizeThatFits:CGSizeMake(cw - 24, CGFLOAT_MAX)];
        CGFloat rH = rSz.height + 24;
        _quizResultBox.frame = CGRectMake(0, qy, cw, rH);
        _quizResultLabel.frame = CGRectMake(12, 12, cw - 24, rSz.height);
        qy += rH + 12;
        _nextBtn.frame = CGRectMake(0, qy, cw, 48); qy += 60;
    }

    _quizContainer.frame = CGRectMake(pad, y, cw, qy);
    return y + qy + bot + 16;
}

- (CGFloat)layoutQuizPicker:(CGFloat)containerW {
    UILabel *lbl = (UILabel *)[_quizPickerArea viewWithTag:501];
    lbl.frame = CGRectMake(10, 8, containerW - 20, 14);
    CGSize sz = [MJTileView sizeForTileSize:MJTileSizeSmall];
    CGFloat gap = 4, x = 10, y = 28;
    for (QuizTileBtn *btn in _quizPickerBtns) {
        if (x + sz.width > containerW - 10) { x = 10; y += sz.height + gap + 4; }
        btn.frame = CGRectMake(x, y, sz.width, sz.height);
        x += sz.width + gap;
    }
    return y + sz.height + 12;
}


// ─── Free mode logic ──────────────────────────────────────────────────────────

- (void)pickerTap:(UITapGestureRecognizer *)tap {
    if (_hand.count >= 13) return;
    MJTileView *tv = (MJTileView *)tap.view;
    [self addTile:tv.tile];
}

- (void)addTile:(MJTile *)tile {
    if (_hand.count >= 13) return;
    [_hand addObject:tile];
    NSInteger idx = _hand.count - 1;
    _slots[idx].tile = tile;
    CGSize sz = [MJTileView sizeForTileSize:MJTileSizeSmall];
    CGFloat slotW = sz.width + 3;
    [_handScroll scrollRectToVisible:CGRectMake(idx * slotW, 0, sz.width, sz.height + 14) animated:YES];
    [self analyze];
}

- (void)removeTileAtSlot:(HandSlotView *)slot {
    NSInteger idx = [_slots indexOfObject:slot];
    if (idx == NSNotFound || idx >= (NSInteger)_hand.count) return;
    [_hand removeObjectAtIndex:idx];
    for (NSInteger i = 0; i < 13; i++) {
        _slots[i].tile = i < (NSInteger)_hand.count ? _hand[i] : nil;
    }
    [self analyze];
}

- (void)clearHand {
    [_hand removeAllObjects];
    for (HandSlotView *s in _slots) s.tile = nil;
    _shantenLabel.text = @"Add tiles to analyze";
    _shantenLabel.textColor = MJPurple;
    _resultLabel.text  = @"";
    [_waitRow    setTiles:@[] size:MJTileSizeSmall];
    [_discardRow setTiles:@[] size:MJTileSizeSmall];
}

- (void)analyze {
    if (_hand.count < 3) {
        _shantenLabel.text = @"Add more tiles…";
        _shantenLabel.textColor = MJPurple;
        _resultLabel.text  = @"";
        return;
    }
    TenpaiResult *r = [TenpaiEngine analyze:_hand];
    if (r.shanten == -1) {
        _shantenLabel.text = @"Complete Hand!";
        _shantenLabel.textColor = MJLime;
    } else if (r.shanten == 0) {
        _shantenLabel.text = @"✓ Tenpai!";
        _shantenLabel.textColor = MJLime;
    } else {
        _shantenLabel.text = [NSString stringWithFormat:@"%ld tile(s) to tenpai", (long)r.shanten];
        _shantenLabel.textColor = MJPurple;
    }
    _resultLabel.text = r.summary;
    [_waitRow    setTiles:r.waitTiles    size:MJTileSizeSmall];
    [_discardRow setTiles:r.bestDiscards size:MJTileSizeSmall];
    [self.view setNeedsLayout];
}

// ─── Quiz mode logic ──────────────────────────────────────────────────────────

- (void)diffChanged {
    [self startNewQuestion];
}

- (void)startNewQuestion {
    _quizAnswered = NO;
    [_selectedCodes removeAllObjects];

    NSInteger diff = _diffSeg.selectedSegmentIndex;
    _quizHand = [TenpaiEngine randomTenpaiHandWithDifficulty:diff];
    TenpaiResult *r = [TenpaiEngine analyze:_quizHand];
    _correctWaits = r.waitTiles;

    [_quizHandRow setTiles:_quizHand size:MJTileSizeSmall];

    // Rebuild picker buttons with unique tile types present in the full tile set
    for (QuizTileBtn *b in _quizPickerBtns) [b removeFromSuperview];
    [_quizPickerBtns removeAllObjects];

    NSArray *suits  = @[@(MJSuitMan), @(MJSuitPin), @(MJSuitSou), @(MJSuitHonor)];
    NSArray *counts = @[@9, @9, @9, @7];
    for (NSInteger s = 0; s < 4; s++) {
        MJSuit suit = [suits[s] integerValue];
        NSInteger cnt = [counts[s] integerValue];
        for (NSInteger n = 1; n <= cnt; n++) {
            MJTile *t = [MJTile tileWithSuit:suit number:n];
            __weak typeof(self) ws = self;
            QuizTileBtn *btn = [[QuizTileBtn alloc] initWithTile:t];
            btn.onTap = ^(QuizTileBtn *b) { [ws quizTileTapped:b]; };
            [_quizPickerArea addSubview:btn];
            [_quizPickerBtns addObject:btn];
        }
    }

    _quizResultBox.hidden = YES;
    _nextBtn.hidden = YES;
    _submitBtn.hidden = NO;
    _quizPrompt.text = @"Which tiles complete this hand?";
    _quizPrompt.textColor = MJIvory;

    [self updateScoreLabel];
    [self.view setNeedsLayout];
}

- (void)quizTileTapped:(QuizTileBtn *)btn {
    if (_quizAnswered) return;
    NSString *code = btn.tile.code;
    if ([_selectedCodes containsObject:code]) {
        [_selectedCodes removeObject:code];
        btn.selected = NO;
    } else {
        [_selectedCodes addObject:code];
        btn.selected = YES;
    }
}

- (void)submitAnswer {
    if (_quizAnswered || _selectedCodes.count == 0) return;
    _quizAnswered = YES;

    // Build set of correct codes
    NSMutableSet *correctCodes = [NSMutableSet set];
    for (MJTile *t in _correctWaits) [correctCodes addObject:t.code];

    BOOL perfect = [_selectedCodes isEqualToSet:correctCodes];
    NSMutableSet *missed  = [correctCodes mutableCopy];
    [missed minusSet:_selectedCodes];
    NSMutableSet *wrong   = [_selectedCodes mutableCopy];
    [wrong minusSet:correctCodes];

    [[MJVault shared] recordQuizResult:perfect];

    // Color the picker buttons
    for (QuizTileBtn *btn in _quizPickerBtns) {
        NSString *code = btn.tile.code;
        if ([correctCodes containsObject:code]) {
            btn.selected = YES; // show correct in purple highlight
        }
    }

    // Build result text
    NSMutableString *msg = [NSMutableString string];
    if (perfect) {
        [msg appendString:@"✓ Perfect! All waits correct."];
    } else {
        if (wrong.count > 0) {
            NSArray *wrongArr = wrong.allObjects;
            [msg appendFormat:@"✗ Wrong: %@\n", [wrongArr componentsJoinedByString:@" "]];
        }
        if (missed.count > 0) {
            NSArray *missedArr = missed.allObjects;
            [msg appendFormat:@"Missed: %@", [missedArr componentsJoinedByString:@" "]];
        }
    }
    NSString *correctStr = [[_correctWaits valueForKey:@"code"] componentsJoinedByString:@" "];
    [msg appendFormat:@"\nCorrect waits: %@", correctStr];

    _quizResultLabel.text = msg;
    _quizResultBox.hidden = NO;
    _quizResultBox.backgroundColor = perfect
        ? [MJLime colorWithAlphaComponent:0.08]
        : [MJPink colorWithAlphaComponent:0.08];
    _quizResultLabel.textColor = perfect ? MJLime : MJPink;
    _nextBtn.hidden = NO;
    _submitBtn.hidden = YES;

    [self updateScoreLabel];
    [self.view setNeedsLayout];
    [_scroll scrollRectToVisible:CGRectMake(0, _scroll.contentSize.height - 100, 1, 100) animated:YES];
}

- (void)nextQuestion {
    [self startNewQuestion];
}

- (void)updateScoreLabel {
    NSInteger total   = [[MJVault shared] quizTotal];
    NSInteger correct = [[MJVault shared] quizCorrect];
    if (total == 0) {
        _scoreLabel.text = @"Quiz Mode — answer to start scoring";
    } else {
        _scoreLabel.text = [NSString stringWithFormat:@"Score: %ld / %ld  (%.0f%%)",
                            (long)correct, (long)total, correct * 100.0 / total];
    }
}

- (void)goBack { [self dismissViewControllerAnimated:YES completion:nil]; }

@end
