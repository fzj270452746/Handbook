// SearchVC.m — yaku search with filter chips

#import "SearchVC.h"
#import "MJTheme.h"
#import "MJVault.h"
#import "MJTileView.h"
#import "YakuDetailVC.h"

// ─── Filter chip ─────────────────────────────────────────────────────────────

@interface FilterChip : UIButton
@property (nonatomic) BOOL active;
- (void)setActive:(BOOL)active animated:(BOOL)animated;
@end

@implementation FilterChip

- (instancetype)initWithTitle:(NSString *)title {
    self = [super init];
    [self setTitle:title forState:UIControlStateNormal];
    self.titleLabel.font = MJFont(14);
    self.layer.cornerRadius = 14;
    self.layer.borderWidth = 1;
    self.contentEdgeInsets = UIEdgeInsetsMake(5, 12, 5, 12);
    [self setActive:NO animated:NO];
    return self;
}

- (void)setActive:(BOOL)active animated:(BOOL)animated {
    _active = active;
    void (^update)(void) = ^{
        self.backgroundColor = active ? MJPurple : UIColor.clearColor;
        self.layer.borderColor = active ? MJPurple.CGColor : [MJPurple colorWithAlphaComponent:0.35].CGColor;
        [self setTitleColor:active ? [UIColor whiteColor] : MJIvoryDim forState:UIControlStateNormal];
    };
    if (animated) [UIView animateWithDuration:0.15 animations:update];
    else update();
}

@end

// ─── SearchVC ────────────────────────────────────────────────────────────────

@interface SearchVC () <UISearchBarDelegate, UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UISearchBar  *searchBar;
@property (nonatomic, strong) UIScrollView *filterScroll;
@property (nonatomic, strong) UITableView  *table;
@property (nonatomic, strong) NSArray<MJYaku *> *results;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSNumber *> *activeFilters;
@property (nonatomic, strong) NSArray<FilterChip *> *chips;
@end

@implementation SearchVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MJDark;
    _activeFilters = [NSMutableDictionary dictionary];
    _results = [[MJVault shared] allYaku];
    [self buildUI];
}

- (void)buildUI {
    UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
    [back setTitle:@"← Back" forState:UIControlStateNormal];
    back.titleLabel.font = MJFontMedium(15);
    [back setTitleColor:MJPurple forState:UIControlStateNormal];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    back.tag = 600;
    [self.view addSubview:back];

    UILabel *title = [UILabel new];
    title.text = @"Search";
    title.font = MJFontBold(20);
    title.textColor = MJIvory;
    title.textAlignment = NSTextAlignmentCenter;
    title.tag = 601;
    [self.view addSubview:title];

    _searchBar = [UISearchBar new];
    _searchBar.placeholder = @"Search yaku by name, romaji, or keyword…";
    _searchBar.barStyle = UIBarStyleDefault;
    _searchBar.searchBarStyle = UISearchBarStyleMinimal;
    _searchBar.tintColor = MJPurple;
    _searchBar.delegate = self;
    if (@available(iOS 13, *)) {
        _searchBar.searchTextField.textColor = MJIvory;
        _searchBar.searchTextField.backgroundColor = MJDarkCard;
    }
    [self.view addSubview:_searchBar];

    _filterScroll = [UIScrollView new];
    _filterScroll.showsHorizontalScrollIndicator = NO;
    [self.view addSubview:_filterScroll];

    NSArray *chipTitles = @[@"Yakuman", @"Closed Only", @"Open OK", @"Beginner", @"Advanced", @"Japan", @"China", @"HK", @"Taiwan"];
    NSMutableArray *chips = [NSMutableArray array];
    CGFloat cx = 8;
    for (NSString *t in chipTitles) {
        FilterChip *chip = [[FilterChip alloc] initWithTitle:t];
        chip.tag = 610 + (NSInteger)[chipTitles indexOfObject:t];
        [chip addTarget:self action:@selector(chipTap:) forControlEvents:UIControlEventTouchUpInside];
        CGFloat cw = [t sizeWithAttributes:@{NSFontAttributeName: MJFont(14)}].width + 32;
        chip.frame = CGRectMake(cx, 4, cw, 32);
        cx += cw + 6;
        [_filterScroll addSubview:chip];
        [chips addObject:chip];
    }
    _filterScroll.contentSize = CGSizeMake(cx + 8, 40);
    _chips = chips;

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    _table.backgroundColor = UIColor.clearColor;
    _table.separatorStyle  = UITableViewCellSeparatorStyleNone;
    _table.dataSource = self;
    _table.delegate   = self;
    [_table registerClass:[UITableViewCell class] forCellReuseIdentifier:@"sc"];
    [self.view addSubview:_table];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w   = self.view.bounds.size.width;
    CGFloat h   = self.view.bounds.size.height;
    CGFloat top = self.view.safeAreaInsets.top;
    CGFloat pad = 16;

    UIButton *back  = (UIButton *)[self.view viewWithTag:600];
    UILabel  *title = (UILabel  *)[self.view viewWithTag:601];
    back.frame  = CGRectMake(pad, top + 10, 80, 28);
    title.frame = CGRectMake(0, top + 12, w, 24);

    _searchBar.frame    = CGRectMake(0, top + 48, w, 44);
    _filterScroll.frame = CGRectMake(0, top + 96, w, 40);
    _table.frame        = CGRectMake(0, top + 140, w, h - top - 140);
}

- (void)chipTap:(FilterChip *)chip {
    NSString *key = chip.titleLabel.text;
    BOOL nowActive = !chip.active;
    [chip setActive:nowActive animated:YES];
    if (nowActive) _activeFilters[key] = @YES;
    else [_activeFilters removeObjectForKey:key];
    [self runSearch:_searchBar.text];
}

- (void)runSearch:(NSString *)query {
    NSArray<MJYaku *> *base = query.length > 0
        ? [[MJVault shared] searchYaku:query region:-1]
        : [[MJVault shared] allYaku];

    NSMutableArray *filtered = [base mutableCopy];
    if (_activeFilters[@"Yakuman"])     [filtered filterUsingPredicate:[NSPredicate predicateWithFormat:@"yakuman == YES"]];
    if (_activeFilters[@"Closed Only"]) [filtered filterUsingPredicate:[NSPredicate predicateWithFormat:@"closedOnly == YES"]];
    if (_activeFilters[@"Open OK"])     [filtered filterUsingPredicate:[NSPredicate predicateWithFormat:@"hanOpen >= 0"]];
    if (_activeFilters[@"Beginner"])    [filtered filterUsingPredicate:[NSPredicate predicateWithFormat:@"difficulty == 0"]];
    if (_activeFilters[@"Advanced"])    [filtered filterUsingPredicate:[NSPredicate predicateWithFormat:@"difficulty == 2"]];
    if (_activeFilters[@"Japan"])       [filtered filterUsingPredicate:[NSPredicate predicateWithFormat:@"region == 0"]];
    if (_activeFilters[@"China"])       [filtered filterUsingPredicate:[NSPredicate predicateWithFormat:@"region == 1"]];
    if (_activeFilters[@"HK"])          [filtered filterUsingPredicate:[NSPredicate predicateWithFormat:@"region == 2"]];
    if (_activeFilters[@"Taiwan"])      [filtered filterUsingPredicate:[NSPredicate predicateWithFormat:@"region == 3"]];

    _results = filtered;
    [_table reloadData];
}

// ─── SearchBar ───────────────────────────────────────────────────────────────

- (void)searchBar:(UISearchBar *)sb textDidChange:(NSString *)text { [self runSearch:text]; }
- (void)searchBarSearchButtonClicked:(UISearchBar *)sb { [sb resignFirstResponder]; }

// ─── TableView ───────────────────────────────────────────────────────────────

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)section {
    return _results.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"sc" forIndexPath:ip];
    cell.backgroundColor = UIColor.clearColor;
    cell.selectionStyle  = UITableViewCellSelectionStyleNone;
    for (UIView *v in cell.contentView.subviews) [v removeFromSuperview];

    MJYaku *y = _results[ip.row];
    CGFloat w = tv.bounds.size.width;
    CGFloat pad = 14;

    UIView *card = [UIView new];
    card.backgroundColor = MJDarkCard;
    card.layer.cornerRadius = 10;
    card.frame = CGRectMake(pad, 4, w - pad*2, 56);
    [cell.contentView addSubview:card];

    CGFloat cw = w - pad*2;

    UILabel *name = [UILabel new];
    name.text = y.nameEN;
    name.font = MJFontBold(17);
    name.textColor = MJIvory;
    name.frame = CGRectMake(12, 8, cw - 88, 20);
    [card addSubview:name];

    UILabel *sub = [UILabel new];
    sub.text = y.romaji.length ? y.romaji : y.nameCN;
    sub.font = MJFont(14);
    sub.textColor = MJIvoryDim;
    sub.frame = CGRectMake(12, 30, cw - 88, 16);
    [card addSubview:sub];

    UILabel *han = [UILabel new];
    han.text = y.yakuman ? @"YAKUMAN" : [NSString stringWithFormat:@"%ld han", (long)y.hanClosed];
    han.font = MJFontBold(13);
    han.textColor = y.yakuman ? MJPink : MJPurple;
    han.textAlignment = NSTextAlignmentRight;
    han.frame = CGRectMake(cw - 76, 8, 68, 20);
    [card addSubview:han];

    NSArray *regionNames = @[@"JP", @"CN", @"HK", @"TW"];
    UILabel *region = [UILabel new];
    region.text = regionNames[MIN((NSInteger)y.region, 3)];
    region.font = MJFont(13);
    region.textColor = MJTeal;
    region.textAlignment = NSTextAlignmentRight;
    region.frame = CGRectMake(cw - 76, 30, 68, 16);
    [card addSubview:region];

    return cell;
}

- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip { return 64; }

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    MJYaku *y = _results[ip.row];
    [[MJVault shared] recordView:y.yakuID];
    YakuDetailVC *vc = [[YakuDetailVC alloc] initWithYaku:y];
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)goBack { [self dismissViewControllerAnimated:YES completion:nil]; }

@end
