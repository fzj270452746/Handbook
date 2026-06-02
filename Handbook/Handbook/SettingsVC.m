// SettingsVC.m — settings with toggle rows and segmented pickers

#import "SettingsVC.h"
#import "MJTheme.h"
#import "MJPopup.h"

static NSString *const kAnimEnabled = @"mj_anim";
static NSString *const kAnimSpeed   = @"mj_speed";
static NSString *const kTileStyle   = @"mj_tile";
static NSString *const kLargeFont   = @"mj_large";

// ─── Toggle row ───────────────────────────────────────────────────────────────

@interface ToggleRow : UIView
- (instancetype)initWithLabel:(NSString *)label key:(NSString *)key;
@end

@implementation ToggleRow {
    UILabel  *_label;
    UISwitch *_sw;
    NSString *_key;
}

- (instancetype)initWithLabel:(NSString *)label key:(NSString *)key {
    self = [super init];
    self.backgroundColor = MJDarkCard;
    self.layer.cornerRadius = 10;
    _key = key;

    _label = [UILabel new];
    _label.text = label;
    _label.font = MJFontMedium(17);
    _label.textColor = MJIvory;
    [self addSubview:_label];

    _sw = [UISwitch new];
    _sw.onTintColor = MJPurple;
    _sw.on = [[NSUserDefaults standardUserDefaults] boolForKey:key];
    [_sw addTarget:self action:@selector(toggled) forControlEvents:UIControlEventValueChanged];
    [self addSubview:_sw];
    return self;
}

- (void)toggled {
    [[NSUserDefaults standardUserDefaults] setBool:_sw.on forKey:_key];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    _label.frame = CGRectMake(14, 0, w - 80, h);
    _sw.center   = CGPointMake(w - 36, h / 2);
}

@end

// ─── Segment row ─────────────────────────────────────────────────────────────

@interface SegmentRow : UIView
- (instancetype)initWithLabel:(NSString *)label items:(NSArray *)items key:(NSString *)key;
@end

@implementation SegmentRow {
    UILabel            *_label;
    UISegmentedControl *_seg;
    NSString           *_key;
}

- (instancetype)initWithLabel:(NSString *)label items:(NSArray *)items key:(NSString *)key {
    self = [super init];
    self.backgroundColor = MJDarkCard;
    self.layer.cornerRadius = 10;
    _key = key;

    _label = [UILabel new];
    _label.text = label;
    _label.font = MJFontMedium(16);
    _label.textColor = MJIvoryDim;
    [self addSubview:_label];

    _seg = [[UISegmentedControl alloc] initWithItems:items];
    _seg.selectedSegmentTintColor = MJPurple;
    [_seg setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor]}  forState:UIControlStateSelected];
    [_seg setTitleTextAttributes:@{NSForegroundColorAttributeName: MJIvory} forState:UIControlStateNormal];
    _seg.selectedSegmentIndex = [[NSUserDefaults standardUserDefaults] integerForKey:key];
    [_seg addTarget:self action:@selector(changed) forControlEvents:UIControlEventValueChanged];
    [self addSubview:_seg];
    return self;
}

- (void)changed {
    [[NSUserDefaults standardUserDefaults] setInteger:_seg.selectedSegmentIndex forKey:_key];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    _label.frame = CGRectMake(14, 10, w - 28, 18);
    _seg.frame   = CGRectMake(14, 32, w - 28, 30);
}

@end

// ─── SettingsVC ───────────────────────────────────────────────────────────────

@interface SettingsVC ()
@property (nonatomic, strong) UIScrollView *scroll;
// keep refs for layout
@property (nonatomic, strong) NSMutableArray<UIView *> *rows;
@property (nonatomic, strong) NSMutableArray<UILabel *> *sectionLabels;
@property (nonatomic, strong) NSMutableArray<NSNumber *> *rowHeights;
@end

@implementation SettingsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MJDark;
    _rows          = [NSMutableArray array];
    _sectionLabels = [NSMutableArray array];
    _rowHeights    = [NSMutableArray array];
    [self buildUI];
}

- (void)buildUI {
    UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
    [back setTitle:@"← Back" forState:UIControlStateNormal];
    back.titleLabel.font = MJFontMedium(15);
    [back setTitleColor:MJPurple forState:UIControlStateNormal];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    back.tag = 800;
    [self.view addSubview:back];

    UILabel *title = [UILabel new];
    title.text = @"Settings";
    title.font = MJFontBold(20);
    title.textColor = MJIvory;
    title.textAlignment = NSTextAlignmentCenter;
    title.tag = 801;
    [self.view addSubview:title];

    _scroll = [UIScrollView new];
    _scroll.backgroundColor = MJDark;
    _scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:_scroll];

    // Build rows — frames set in viewDidLayoutSubviews
    [self addSection:@"APPEARANCE"];
    [self addToggle:@"Dark Mode"         key:@"mj_dark"  height:48];
    [self addToggle:@"Large Text"        key:kLargeFont  height:48];

    [self addSection:@"ANIMATION"];
    [self addToggle:@"Enable Animations" key:kAnimEnabled height:48];
    [self addSegment:@"Animation Speed"  items:@[@"0.5×",@"1×",@"2×"] key:kAnimSpeed height:72];

    [self addSection:@"TILE STYLE"];
    [self addSegment:@"Tile Design"      items:@[@"Standard",@"Japanese",@"HK"] key:kTileStyle height:72];

    [self addSection:@"DATA"];
    [self addActionBtn:@"Clear Recent Views" color:MJPink tag:810];
    [self addActionBtn:@"Clear All Favorites" color:MJPink tag:811];

    // Version label
    UILabel *ver = [UILabel new];
    ver.text = @"Mahjong Handbook  v1.0";
    ver.font = MJFont(12);
    ver.textColor = MJIvoryDim;
    ver.textAlignment = NSTextAlignmentCenter;
    ver.tag = 820;
    [_scroll addSubview:ver];
}

- (void)addSection:(NSString *)text {
    UILabel *l = [UILabel new];
    l.text = text;
    l.font = MJFontBold(13);
    l.textColor = MJPurple;
    [_scroll addSubview:l];
    [_sectionLabels addObject:l];
    [_rows addObject:l];
    [_rowHeights addObject:@(-1)]; // -1 = section label
}

- (void)addToggle:(NSString *)label key:(NSString *)key height:(CGFloat)h {
    ToggleRow *r = [[ToggleRow alloc] initWithLabel:label key:key];
    [_scroll addSubview:r];
    [_rows addObject:r];
    [_rowHeights addObject:@(h)];
}

- (void)addSegment:(NSString *)label items:(NSArray *)items key:(NSString *)key height:(CGFloat)h {
    SegmentRow *r = [[SegmentRow alloc] initWithLabel:label items:items key:key];
    [_scroll addSubview:r];
    [_rows addObject:r];
    [_rowHeights addObject:@(h)];
}

- (void)addActionBtn:(NSString *)title color:(UIColor *)color tag:(NSInteger)tag {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = MJFontMedium(17);
    [b setTitleColor:color forState:UIControlStateNormal];
    b.backgroundColor = MJDarkCard;
    b.layer.cornerRadius = 10;
    b.tag = tag;
    [b addTarget:self action:@selector(actionTap:) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:b];
    [_rows addObject:b];
    [_rowHeights addObject:@(48)];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w   = self.view.bounds.size.width;
    CGFloat h   = self.view.bounds.size.height;
    CGFloat top = self.view.safeAreaInsets.top;
    CGFloat bot = self.view.safeAreaInsets.bottom;
    CGFloat pad = 16;
    CGFloat navH = 48;

    UIButton *back  = (UIButton *)[self.view viewWithTag:800];
    UILabel  *title = (UILabel  *)[self.view viewWithTag:801];
    back.frame  = CGRectMake(pad, top + 10, 80, 28);
    title.frame = CGRectMake(0, top + 12, w, 24);

    _scroll.frame = CGRectMake(0, top + navH, w, h - top - navH);

    CGFloat cw = w - pad * 2;
    CGFloat y  = 12;

    for (NSInteger i = 0; i < (NSInteger)_rows.count; i++) {
        UIView *row = _rows[i];
        CGFloat rh  = [_rowHeights[i] floatValue];

        if (rh < 0) {
            // section label
            row.frame = CGRectMake(pad, y, cw, 16);
            y += 22;
        } else {
            row.frame = CGRectMake(pad, y, cw, rh);
            y += rh + 8;
        }
    }

    y += 8;
    UILabel *ver = (UILabel *)[_scroll viewWithTag:820];
    ver.frame = CGRectMake(pad, y, cw, 20);
    y += 20 + bot + 16;

    _scroll.contentSize = CGSizeMake(w, y);
}

- (void)actionTap:(UIButton *)b {
    if (b.tag == 810) {
        [MJPopup showTitle:@"Clear Recent Views"
                   message:@"This will remove all recently viewed yaku from your history."
                        in:self
                   confirm:^{
            [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"mj_recent"];
        }];
    } else {
        [MJPopup showTitle:@"Clear Favorites"
                   message:@"This will remove all starred yaku. This cannot be undone."
                        in:self
                   confirm:^{
            [[NSUserDefaults standardUserDefaults] removeObjectForKey:@"mj_favs"];
        }];
    }
}

- (void)goBack { [self dismissViewControllerAnimated:YES completion:nil]; }

@end
