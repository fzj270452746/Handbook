// EncyclopediaVC.m — yaku list with region filter + card/list toggle

#import "EncyclopediaVC.h"
#import "MJTheme.h"
#import "MJVault.h"
#import "MJTileView.h"
#import "YakuDetailVC.h"

// ─── Yaku list cell ──────────────────────────────────────────────────────────

@interface YakuListCell : UITableViewCell
- (void)configure:(MJYaku *)yaku;
@end

@implementation YakuListCell {
    UILabel       *_nameLabel;
    UILabel       *_romajiLabel;
    UILabel       *_hanBadge;
    UILabel       *_diffLabel;
    UIView        *_yakumanBar;
    UIView        *_statusDot;
    MJTileRowView *_tileRow;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    self.backgroundColor = UIColor.clearColor;
    self.selectionStyle  = UITableViewCellSelectionStyleNone;

    UIView *card = [UIView new];
    card.backgroundColor = MJDarkCard;
    card.layer.cornerRadius = 12;
    card.layer.shadowColor   = [UIColor colorWithRed:0.55 green:0.36 blue:0.96 alpha:0.10].CGColor;
    card.layer.shadowOffset  = CGSizeMake(0, 3);
    card.layer.shadowRadius  = 8;
    card.layer.shadowOpacity = 1;
    card.tag = 99;
    [self.contentView addSubview:card];

    _yakumanBar = [UIView new];
    _yakumanBar.backgroundColor = MJPink;
    _yakumanBar.layer.cornerRadius = 3;
    [card addSubview:_yakumanBar];

    _nameLabel = [UILabel new];
    _nameLabel.font = MJFontBold(19);
    _nameLabel.textColor = MJIvory;
    [card addSubview:_nameLabel];

    _romajiLabel = [UILabel new];
    _romajiLabel.font = MJFont(14);
    _romajiLabel.textColor = MJIvoryDim;
    [card addSubview:_romajiLabel];

    _hanBadge = [UILabel new];
    _hanBadge.font = MJFontBold(13);
    _hanBadge.textColor = [UIColor whiteColor];
    _hanBadge.textAlignment = NSTextAlignmentCenter;
    _hanBadge.layer.cornerRadius = 8;
    _hanBadge.layer.masksToBounds = YES;
    [card addSubview:_hanBadge];

    _diffLabel = [UILabel new];
    _diffLabel.font = MJFont(13);
    [card addSubview:_diffLabel];

    _tileRow = [MJTileRowView new];
    [card addSubview:_tileRow];

    _statusDot = [UIView new];
    _statusDot.layer.cornerRadius = 5;
    [card addSubview:_statusDot];

    return self;
}

- (void)configure:(MJYaku *)yaku {
    _nameLabel.text   = yaku.nameEN;
    _romajiLabel.text = yaku.romaji.length ? yaku.romaji : yaku.nameCN;

    if (yaku.yakuman) {
        _hanBadge.text = @"YAKUMAN";
        _hanBadge.backgroundColor = MJPink;
    } else {
        _hanBadge.text = [NSString stringWithFormat:@" %ld han ", (long)yaku.hanClosed];
        _hanBadge.backgroundColor = MJPurple;
    }

    NSString *diffs[] = {@"●", @"●●", @"●●●"};
    UIColor  *diffColors[] = {nil, nil, nil};
    diffColors[0] = MJLime;
    diffColors[1] = MJOrange;
    diffColors[2] = MJPink;
    NSInteger d = MIN(yaku.difficulty, 2);
    _diffLabel.text      = diffs[d];
    _diffLabel.textColor = diffColors[d];

    _yakumanBar.hidden = !yaku.yakuman;

    NSArray<MJTile *> *tiles = [MJTile tilesFromString:yaku.exampleTiles];
    NSArray<MJTile *> *preview = tiles.count > 8 ? [tiles subarrayWithRange:NSMakeRange(0, 8)] : tiles;
    [_tileRow setTiles:preview size:MJTileSizeSmall];

    NSInteger status = [[MJVault shared] learningStatusForYaku:yaku.yakuID];
    UIColor *dotColors[] = {[UIColor clearColor], MJOrange, MJLime};
    _statusDot.backgroundColor = dotColors[MIN(status, 2)];
    _statusDot.layer.borderWidth = (status == 0) ? 1 : 0;
    _statusDot.layer.borderColor = MJSeparator.CGColor;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    UIView *card = [self.contentView viewWithTag:99];
    card.frame = CGRectMake(12, 5, w - 24, self.contentView.bounds.size.height - 10);
    CGFloat cw = card.bounds.size.width;

    _yakumanBar.frame  = CGRectMake(0, 0, 4, card.bounds.size.height);
    _nameLabel.frame   = CGRectMake(12, 10, cw - 88, 24);
    _romajiLabel.frame = CGRectMake(12, 36, cw - 88, 18);
    _hanBadge.frame    = CGRectMake(cw - 78, 10, 70, 24);
    _diffLabel.frame   = CGRectMake(cw - 78, 38, 70, 18);
    _tileRow.frame     = CGRectMake(12, 62, cw - 24, 42);
    _statusDot.frame   = CGRectMake(cw - 18, 6, 10, 10);
}

+ (CGFloat)rowHeight { return 116; }

@end

// ─── Region tab bar ──────────────────────────────────────────────────────────

@interface RegionTabBar : UIView
@property (nonatomic) NSInteger selectedIndex;
@property (nonatomic, copy) void (^onChange)(NSInteger);
@end

@implementation RegionTabBar {
    NSArray<UIButton *> *_buttons;
    UIView *_indicator;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    self.backgroundColor = MJDarkCard;
    self.layer.cornerRadius = 10;

    NSArray *titles = @[@"Japan", @"China", @"HK", @"Taiwan"];
    NSMutableArray *btns = [NSMutableArray array];
    for (NSInteger i = 0; i < 4; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font = MJFontMedium(15);
        [b setTitleColor:MJIvoryDim forState:UIControlStateNormal];
        [b setTitleColor:[UIColor whiteColor] forState:UIControlStateSelected];
        b.tag = i;
        [b addTarget:self action:@selector(tap:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:b];
        [btns addObject:b];
    }
    _buttons = btns;

    _indicator = [UIView new];
    _indicator.backgroundColor = MJPurple;
    _indicator.layer.cornerRadius = 8;
    [self insertSubview:_indicator atIndex:0];

    _selectedIndex = 0;
    [self updateSelection];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width / 4;
    CGFloat h = self.bounds.size.height;
    for (NSInteger i = 0; i < 4; i++) {
        _buttons[i].frame = CGRectMake(w * i, 0, w, h);
    }
    [self updateIndicatorAnimated:NO];
}

- (void)tap:(UIButton *)b {
    _selectedIndex = b.tag;
    [self updateSelection];
    if (_onChange) _onChange(_selectedIndex);
}

- (void)updateSelection {
    for (UIButton *b in _buttons) b.selected = (b.tag == _selectedIndex);
    [self updateIndicatorAnimated:YES];
}

- (void)updateIndicatorAnimated:(BOOL)animated {
    CGFloat w = self.bounds.size.width / 4;
    CGRect r = CGRectMake(w * _selectedIndex + 2, 2, w - 4, self.bounds.size.height - 4);
    if (animated) {
        [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            self->_indicator.frame = r;
        } completion:nil];
    } else {
        _indicator.frame = r;
    }
}

@end

// ─── EncyclopediaVC ──────────────────────────────────────────────────────────

@interface EncyclopediaVC () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) RegionTabBar  *regionBar;
@property (nonatomic, strong) UIScrollView  *filterScroll;
@property (nonatomic, strong) UITableView   *table;
@property (nonatomic, strong) NSArray<MJYaku *> *displayList;
@property (nonatomic) MJRegion currentRegion;
@property (nonatomic) NSInteger statusFilter; // -1=all, 0=unlearned, 1=learning, 2=mastered
@end

@implementation EncyclopediaVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MJDark;
    _currentRegion = MJRegionJP;
    _statusFilter  = -1;
    [self buildUI];
    [self reload];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [_table reloadData]; // refresh status dots after returning from detail
}

- (void)buildUI {
    // Nav bar
    UIView *nav = [UIView new];
    nav.backgroundColor = MJDark;
    [self.view addSubview:nav];

    UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
    [back setTitle:@"← Back" forState:UIControlStateNormal];
    back.titleLabel.font = MJFontMedium(15);
    [back setTitleColor:MJPurple forState:UIControlStateNormal];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    [nav addSubview:back];

    UILabel *title = [UILabel new];
    title.text = @"Encyclopedia";
    title.font = MJFontBold(20);
    title.textColor = MJIvory;
    [nav addSubview:title];

    nav.tag = 200;
    back.tag = 201;
    title.tag = 202;

    _regionBar = [[RegionTabBar alloc] initWithFrame:CGRectZero];
    __weak typeof(self) ws = self;
    _regionBar.onChange = ^(NSInteger idx) {
        ws.currentRegion = (MJRegion)idx;
        [ws reload];
    };
    [self.view addSubview:_regionBar];

    // Status filter chips
    _filterScroll = [UIScrollView new];
    _filterScroll.showsHorizontalScrollIndicator = NO;
    _filterScroll.backgroundColor = UIColor.clearColor;
    [self.view addSubview:_filterScroll];

    NSArray *filterTitles = @[@"All", @"New", @"Learning", @"Mastered"];
    CGFloat fx = 0;
    for (NSInteger i = 0; i < 4; i++) {
        UIButton *chip = [UIButton buttonWithType:UIButtonTypeCustom];
        [chip setTitle:filterTitles[i] forState:UIControlStateNormal];
        chip.titleLabel.font = MJFontMedium(14);
        chip.layer.cornerRadius = 12;
        chip.layer.borderWidth = 1;
        chip.tag = 210 + i;
        [chip addTarget:self action:@selector(filterTap:) forControlEvents:UIControlEventTouchUpInside];
        CGFloat cw = [filterTitles[i] sizeWithAttributes:@{NSFontAttributeName: MJFontMedium(14)}].width + 24;
        chip.frame = CGRectMake(fx, 0, cw, 28);
        fx += cw + 8;
        [_filterScroll addSubview:chip];
    }
    _filterScroll.contentSize = CGSizeMake(fx, 28);
    [self updateFilterChips];

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _table.backgroundColor = UIColor.clearColor;
    _table.separatorStyle  = UITableViewCellSeparatorStyleNone;
    _table.dataSource = self;
    _table.delegate   = self;
    [_table registerClass:[YakuListCell class] forCellReuseIdentifier:@"yc"];
    [self.view addSubview:_table];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w   = self.view.bounds.size.width;
    CGFloat h   = self.view.bounds.size.height;
    CGFloat top = self.view.safeAreaInsets.top;
    CGFloat pad = 16;

    UIView *nav = [self.view viewWithTag:200];
    nav.frame = CGRectMake(0, 0, w, top + 50);

    UIButton *back = (UIButton *)[self.view viewWithTag:201];
    back.frame = CGRectMake(pad, top + 11, 80, 28);

    UILabel *title = (UILabel *)[self.view viewWithTag:202];
    title.frame = CGRectMake(0, top + 13, w, 24);
    title.textAlignment = NSTextAlignmentCenter;

    _regionBar.frame = CGRectMake(pad, top + 52, w - pad*2, 36);
    _filterScroll.frame = CGRectMake(pad, top + 96, w - pad*2, 28);
    _table.frame = CGRectMake(0, top + 132, w, h - top - 132);
}

- (void)reload {
    _displayList = [[MJVault shared] yakuForRegion:_currentRegion learningStatus:_statusFilter];
    [_table reloadData];
}

- (void)filterTap:(UIButton *)b {
    NSInteger idx = b.tag - 210;
    _statusFilter = (idx == 0) ? -1 : idx - 1;
    [self updateFilterChips];
    [self reload];
}

- (void)updateFilterChips {
    NSArray *filterTitles = @[@"All", @"New", @"Learning", @"Mastered"];
    UIColor *activeColors[] = {MJPurple, MJIvoryDim, MJOrange, MJLime};
    for (NSInteger i = 0; i < 4; i++) {
        UIButton *chip = (UIButton *)[_filterScroll viewWithTag:210 + i];
        BOOL active = (i == 0 && _statusFilter == -1) || (i > 0 && _statusFilter == i - 1);
        UIColor *c = activeColors[i];
        chip.backgroundColor = active ? [c colorWithAlphaComponent:0.12] : UIColor.clearColor;
        chip.layer.borderColor = active ? c.CGColor : MJSeparator.CGColor;
        [chip setTitleColor:active ? c : MJIvoryDim forState:UIControlStateNormal];
    }
}

- (void)goBack { [self dismissViewControllerAnimated:YES completion:nil]; }

// ─── TableView ───────────────────────────────────────────────────────────────

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)section {
    return _displayList.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    YakuListCell *cell = [tv dequeueReusableCellWithIdentifier:@"yc" forIndexPath:ip];
    [cell configure:_displayList[ip.row]];
    return cell;
}

- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    return [YakuListCell rowHeight];
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    MJYaku *y = _displayList[ip.row];
    [[MJVault shared] recordView:y.yakuID];
    YakuDetailVC *vc = [[YakuDetailVC alloc] initWithYaku:y];
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:vc animated:YES completion:nil];
}

@end
