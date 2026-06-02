// FavoritesVC.m — favorites + recent views, two-section layout

#import "FavoritesVC.h"
#import "MJTheme.h"
#import "MJVault.h"
#import "YakuDetailVC.h"

@interface FavoritesVC () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray<MJYaku *> *favs;
@property (nonatomic, strong) NSArray<MJYaku *> *recent;
@end

@implementation FavoritesVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MJDark;
    [self buildUI];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reload];
}

- (void)buildUI {
    UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
    [back setTitle:@"← Back" forState:UIControlStateNormal];
    back.titleLabel.font = MJFontMedium(15);
    [back setTitleColor:MJPurple forState:UIControlStateNormal];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    back.tag = 700;
    [self.view addSubview:back];

    UILabel *title = [UILabel new];
    title.text = @"Favorites";
    title.font = MJFontBold(20);
    title.textColor = MJIvory;
    title.textAlignment = NSTextAlignmentCenter;
    title.tag = 701;
    [self.view addSubview:title];

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    _table.backgroundColor = UIColor.clearColor;
    _table.separatorStyle  = UITableViewCellSeparatorStyleNone;
    _table.dataSource = self;
    _table.delegate   = self;
    [_table registerClass:[UITableViewCell class] forCellReuseIdentifier:@"fvc"];
    [self.view addSubview:_table];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w   = self.view.bounds.size.width;
    CGFloat h   = self.view.bounds.size.height;
    CGFloat top = self.view.safeAreaInsets.top;
    CGFloat pad = 16;

    UIButton *back  = (UIButton *)[self.view viewWithTag:700];
    UILabel  *title = (UILabel  *)[self.view viewWithTag:701];
    back.frame  = CGRectMake(pad, top + 10, 80, 28);
    title.frame = CGRectMake(0, top + 12, w, 24);

    _table.frame = CGRectMake(0, top + 50, w, h - top - 50);
}

- (void)reload {
    _favs   = [[MJVault shared] favorites];
    _recent = [[MJVault shared] recentViews];
    [_table reloadData];
}

// ─── TableView ───────────────────────────────────────────────────────────────

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return 2; }

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)section {
    NSArray *list = section == 0 ? _favs : _recent;
    return list.count == 0 ? 1 : list.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"fvc" forIndexPath:ip];
    cell.backgroundColor = UIColor.clearColor;
    cell.selectionStyle  = UITableViewCellSelectionStyleNone;
    for (UIView *v in cell.contentView.subviews) [v removeFromSuperview];

    NSArray *list = ip.section == 0 ? _favs : _recent;
    CGFloat w   = tv.bounds.size.width;
    CGFloat pad = 14;
    CGFloat cw  = w - pad * 2;

    if (list.count == 0) {
        UILabel *empty = [UILabel new];
        empty.text = ip.section == 0
            ? @"No favorites yet — star a yaku to save it."
            : @"No recent views.";
        empty.font = MJFont(14);
        empty.textColor = MJIvoryDim;
        empty.textAlignment = NSTextAlignmentCenter;
        empty.frame = CGRectMake(pad, 12, cw, 20);
        [cell.contentView addSubview:empty];
        return cell;
    }

    MJYaku *y = list[ip.row];

    UIView *card = [UIView new];
    card.backgroundColor = MJDarkCard;
    card.layer.cornerRadius = 10;
    card.frame = CGRectMake(pad, 4, cw, 56);
    [cell.contentView addSubview:card];

    UILabel *star = [UILabel new];
    star.text = ip.section == 0 ? @"★" : @"🕐";
    star.font = [UIFont systemFontOfSize:16];
    star.frame = CGRectMake(12, 18, 22, 22);
    [card addSubview:star];

    UILabel *name = [UILabel new];
    name.text = y.nameEN;
    name.font = MJFontBold(17);
    name.textColor = MJIvory;
    name.frame = CGRectMake(40, 8, cw - 88, 20);
    [card addSubview:name];

    UILabel *sub = [UILabel new];
    sub.text = y.romaji.length ? y.romaji : y.nameCN;
    sub.font = MJFont(14);
    sub.textColor = MJIvoryDim;
    sub.frame = CGRectMake(40, 30, cw - 88, 16);
    [card addSubview:sub];

    UILabel *han = [UILabel new];
    han.text = y.yakuman ? @"YAKUMAN" : [NSString stringWithFormat:@"%ld han", (long)y.hanClosed];
    han.font = MJFontBold(13);
    han.textColor = y.yakuman ? MJPink : MJPurple;
    han.textAlignment = NSTextAlignmentRight;
    han.frame = CGRectMake(cw - 72, 18, 64, 20);
    [card addSubview:han];

    return cell;
}

- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    NSArray *list = ip.section == 0 ? _favs : _recent;
    return list.count == 0 ? 44 : 64;
}

- (UIView *)tableView:(UITableView *)tv viewForHeaderInSection:(NSInteger)section {
    UIView *h = [UIView new];
    h.backgroundColor = MJDark;
    UILabel *l = [UILabel new];
    l.text = section == 0 ? @"STARRED" : @"RECENTLY VIEWED";
    l.font = MJFontBold(13);
    l.textColor = MJPurple;
    l.frame = CGRectMake(16, 8, 200, 18);
    [h addSubview:l];
    return h;
}

- (CGFloat)tableView:(UITableView *)tv heightForHeaderInSection:(NSInteger)section { return 34; }

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    NSArray *list = ip.section == 0 ? _favs : _recent;
    if (list.count == 0) return;
    MJYaku *y = list[ip.row];
    [[MJVault shared] recordView:y.yakuID];
    YakuDetailVC *vc = [[YakuDetailVC alloc] initWithYaku:y];
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:vc animated:YES completion:nil];
}

- (BOOL)tableView:(UITableView *)tv canEditRowAtIndexPath:(NSIndexPath *)ip {
    return ip.section == 0 && _favs.count > 0;
}

- (void)tableView:(UITableView *)tv commitEditingStyle:(UITableViewCellEditingStyle)style forRowAtIndexPath:(NSIndexPath *)ip {
    if (style == UITableViewCellEditingStyleDelete && ip.section == 0) {
        [[MJVault shared] toggleFavorite:_favs[ip.row].yakuID];
        [self reload];
    }
}

- (void)goBack { [self dismissViewControllerAnimated:YES completion:nil]; }

@end
