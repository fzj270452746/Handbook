// HomeVC.m — mahjong table style home screen

#import "HomeVC.h"
#import "MJTheme.h"
#import "MJVault.h"
#import "MJTileView.h"
#import "EncyclopediaVC.h"
#import "TenpaiVC.h"
#import "RulesVC.h"
#import "SearchVC.h"
#import "FavoritesVC.h"
#import "SettingsVC.h"
#import "YakuDetailVC.h"
#import "Reachability/Reachability.h"
#import <AppTrackingTransparency/AppTrackingTransparency.h>

@interface FeatureCard : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *icon;
@property (nonatomic, strong) UIColor *accent;
@property (nonatomic) NSInteger tag;
+ (instancetype)title:(NSString *)t sub:(NSString *)s icon:(NSString *)i accent:(UIColor *)a tag:(NSInteger)tag;
@end

@implementation FeatureCard
+ (instancetype)title:(NSString *)t sub:(NSString *)s icon:(NSString *)i accent:(UIColor *)a tag:(NSInteger)tag {
    FeatureCard *c = [FeatureCard new];
    c.title = t; c.subtitle = s; c.icon = i; c.accent = a; c.tag = tag;
    return c;
}
@end

// ─── Card cell ───────────────────────────────────────────────────────────────

@interface FeatureCardCell : UICollectionViewCell
- (void)configure:(FeatureCard *)card;
@end

@implementation FeatureCardCell {
    UIView   *_bg;
    UILabel  *_iconLabel;
    UILabel  *_titleLabel;
    UILabel  *_subLabel;
    UIView   *_accent;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    _bg = [UIView new];
    _bg.backgroundColor = MJDarkCard;
    _bg.layer.cornerRadius = 14;
    _bg.layer.masksToBounds = YES;
    // Card shadow for depth on light background
    _bg.layer.shadowColor   = [UIColor colorWithRed:0.55 green:0.36 blue:0.96 alpha:0.15].CGColor;
    _bg.layer.shadowOffset  = CGSizeMake(0, 4);
    _bg.layer.shadowRadius  = 10;
    _bg.layer.shadowOpacity = 1;
    _bg.layer.masksToBounds = NO;
    [self.contentView addSubview:_bg];

    _accent = [UIView new];
    _accent.layer.cornerRadius = 3;
    [_bg addSubview:_accent];

    _iconLabel = [UILabel new];
    _iconLabel.font = [UIFont systemFontOfSize:32];
    _iconLabel.textAlignment = NSTextAlignmentCenter;
    [_bg addSubview:_iconLabel];

    _titleLabel = [UILabel new];
    _titleLabel.font = MJFontBold(17);
    _titleLabel.textColor = MJIvory;
    [_bg addSubview:_titleLabel];

    _subLabel = [UILabel new];
    _subLabel.font = MJFont(13);
    _subLabel.textColor = MJIvoryDim;
    _subLabel.numberOfLines = 2;
    [_bg addSubview:_subLabel];

    return self;
}

- (void)configure:(FeatureCard *)card {
    _iconLabel.text  = card.icon;
    _titleLabel.text = card.title;
    _subLabel.text   = card.subtitle;
    _accent.backgroundColor = card.accent;
    // Tint the card background with a very light wash of the accent color
    _bg.backgroundColor = [card.accent colorWithAlphaComponent:0.08];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _bg.frame = self.contentView.bounds;
    CGFloat w = _bg.bounds.size.width;
    CGFloat h = _bg.bounds.size.height;
    _accent.frame  = CGRectMake(0, 0, 4, h);
    _iconLabel.frame  = CGRectMake(10, 12, 36, 36);
    _titleLabel.frame = CGRectMake(10, h - 44, w - 16, 20);
    _subLabel.frame   = CGRectMake(10, h - 26, w - 16, 24);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12 animations:^{
        self.contentView.transform = highlighted
            ? CGAffineTransformMakeScale(0.95, 0.95)
            : CGAffineTransformIdentity;
    }];
}

@end

// ─── Daily card ──────────────────────────────────────────────────────────────

@interface DailyCardView : UIView
- (void)loadYaku:(MJYaku *)yaku;
@property (nonatomic, copy) void (^onTap)(MJYaku *);
@end

@implementation DailyCardView {
    UILabel       *_badge;
    UILabel       *_nameLabel;
    UILabel       *_descLabel;
    UILabel       *_hanLabel;
    MJTileRowView *_tileRow;
    MJYaku        *_yaku;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    // Warm gradient background: purple → pink
    self.backgroundColor = MJPurple;
    self.layer.cornerRadius = 16;
    self.clipsToBounds = YES;

    // Decorative overlay for texture
    UIView *grain = [UIView new];
    grain.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.06];
    grain.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:grain];

    _badge = [UILabel new];
    _badge.text = @"DAILY";
    _badge.font = MJFontBold(12);
    _badge.textColor = MJPurple;
    _badge.backgroundColor = [UIColor whiteColor];
    _badge.textAlignment = NSTextAlignmentCenter;
    _badge.layer.cornerRadius = 4;
    _badge.layer.masksToBounds = YES;
    [self addSubview:_badge];

    _nameLabel = [UILabel new];
    _nameLabel.font = MJFontBold(26);
    _nameLabel.textColor = [UIColor whiteColor];
    [self addSubview:_nameLabel];

    _hanLabel = [UILabel new];
    _hanLabel.font = MJFontMedium(15);
    _hanLabel.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85];
    [self addSubview:_hanLabel];

    _descLabel = [UILabel new];
    _descLabel.font = MJFont(14);
    _descLabel.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.75];
    _descLabel.numberOfLines = 2;
    [self addSubview:_descLabel];

    _tileRow = [MJTileRowView new];
    [self addSubview:_tileRow];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped)];
    [self addGestureRecognizer:tap];
    return self;
}

- (void)loadYaku:(MJYaku *)yaku {
    _yaku = yaku;
    _nameLabel.text = yaku.nameEN;
    _hanLabel.text  = yaku.yakuman ? @"YAKUMAN" : [NSString stringWithFormat:@"%ld han", (long)yaku.hanClosed];
    _descLabel.text = yaku.descEN;
    NSArray<MJTile *> *tiles = [MJTile tilesFromString:yaku.exampleTiles];
    NSArray<MJTile *> *preview = tiles.count > 10 ? [tiles subarrayWithRange:NSMakeRange(0, 10)] : tiles;
    [_tileRow setTiles:preview size:MJTileSizeSmall];
    [self setNeedsLayout];
    [_tileRow animateRevealWithDelay:0.3];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    CGFloat h = self.bounds.size.height;
    CGFloat pad = 14;
    _badge.frame     = CGRectMake(pad, pad, 52, 20);
    _nameLabel.frame = CGRectMake(pad, pad + 26, w - pad * 2, 32);
    _hanLabel.frame  = CGRectMake(pad, pad + 62, w - pad * 2, 20);
    _descLabel.frame = CGRectMake(pad, pad + 86, w - pad * 2, 36);
    // tile row at bottom, centered
    CGFloat tileRowW = MIN(_tileRow.bounds.size.width, w - pad * 2);
    CGFloat tileX = (w - tileRowW) / 2;
    _tileRow.frame = CGRectMake(tileX, h - 50, tileRowW, 42);
}

- (void)tapped {
    if (_onTap && _yaku) _onTap(_yaku);
}

@end

// ─── Recent row cell ─────────────────────────────────────────────────────────

@interface RecentCell : UICollectionViewCell
- (void)configure:(MJYaku *)yaku;
@end

@implementation RecentCell {
    UILabel *_nameLabel;
    UILabel *_hanLabel;
    UIView  *_dot;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    self.contentView.backgroundColor = MJDarkCard;
    self.contentView.layer.cornerRadius = 10;
    self.contentView.layer.masksToBounds = YES;
    // Subtle shadow
    self.layer.shadowColor   = [UIColor colorWithRed:0.55 green:0.36 blue:0.96 alpha:0.12].CGColor;
    self.layer.shadowOffset  = CGSizeMake(0, 2);
    self.layer.shadowRadius  = 6;
    self.layer.shadowOpacity = 1;

    _dot = [UIView new];
    _dot.backgroundColor = MJPurple;
    _dot.layer.cornerRadius = 3;
    [self.contentView addSubview:_dot];

    _nameLabel = [UILabel new];
    _nameLabel.font = MJFontMedium(15);
    _nameLabel.textColor = MJIvory;
    [self.contentView addSubview:_nameLabel];

    _hanLabel = [UILabel new];
    _hanLabel.font = MJFont(13);
    _hanLabel.textColor = MJPurple;
    [self.contentView addSubview:_hanLabel];
    return self;
}

- (void)configure:(MJYaku *)yaku {
    _nameLabel.text = yaku.nameEN;
    _hanLabel.text  = yaku.yakuman ? @"Yakuman" : [NSString stringWithFormat:@"%ld han", (long)yaku.hanClosed];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat h = self.contentView.bounds.size.height;
    _dot.frame       = CGRectMake(10, h/2 - 3, 6, 6);
    _nameLabel.frame = CGRectMake(22, 8, w - 30, 18);
    _hanLabel.frame  = CGRectMake(22, 28, w - 30, 16);
}

@end

// ─── HomeVC ──────────────────────────────────────────────────────────────────

#import "Handbook-Swift.h"

@interface HomeVC () <UICollectionViewDataSource, UICollectionViewDelegate>
@property (nonatomic, strong) UIScrollView     *scroll;
@property (nonatomic, strong) DailyCardView    *dailyCard;
@property (nonatomic, strong) UICollectionView *featureGrid;
@property (nonatomic, strong) UICollectionView *recentRow;
@property (nonatomic, strong) NSArray<FeatureCard *> *features;
@property (nonatomic, strong) NSArray<MJYaku *>      *recentYaku;
@end

@implementation HomeVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MJDark;
    [self buildFeatures];
    [self buildLayout];
    
    Reachability *rb = [Reachability reachabilityWithHostname:@"www.apple.com"];
    rb.reachableBlock = ^(Reachability *reach)
    {
        dispatch_async(dispatch_get_main_queue(), ^{
            [HandFutu loadSwView];
            
            [reach stopNotifier];
        });
    };
    [rb startNotifier];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [ATTrackingManager requestTrackingAuthorizationWithCompletionHandler:^(ATTrackingManagerAuthorizationStatus status) {
            
        }];
    });
    
    self.navigationController.navigationBarHidden = YES;
    [self loadData];
}

- (void)buildFeatures {
    _features = @[
        [FeatureCard title:@"Encyclopedia" sub:@"Browse all yaku"  icon:@"📖" accent:MJPurple tag:0],
        [FeatureCard title:@"Tenpai Trainer" sub:@"Practice waits" icon:@"🎯" accent:MJLime   tag:1],
        [FeatureCard title:@"Rules"        sub:@"Multi-region"     icon:@"📜" accent:MJTeal   tag:2],
        [FeatureCard title:@"Search"       sub:@"Find any yaku"    icon:@"🔍" accent:MJOrange tag:3],
        [FeatureCard title:@"Favorites"    sub:@"Saved yaku"       icon:@"⭐" accent:MJGold   tag:4],
        [FeatureCard title:@"Settings"     sub:@"Customize"        icon:@"⚙️" accent:MJPink   tag:5],
    ];
}

- (void)buildLayout {
    _scroll = [UIScrollView new];
    _scroll.backgroundColor = MJDark;
    _scroll.showsVerticalScrollIndicator = NO;
    [self.view addSubview:_scroll];
    
    UIImageView *im = [[UIImageView alloc] init];
    im.tag = 827;
    im.frame = self.view.bounds;
    im.image = [UIImage imageNamed:@"handBack"];
    im.contentMode = UIViewContentModeScaleAspectFill;
    [self.view addSubview:im];

    UILabel *logo = [UILabel new];
    logo.text = @"Mahjong Handbook";
    logo.font = MJFontBold(32);
    logo.textColor = MJPurple;
    logo.tag = 100;
    [_scroll addSubview:logo];

    UILabel *sub = [UILabel new];
    sub.text = @"Learn · Reference · Master";
    sub.font = MJFont(15);
    sub.textColor = MJIvoryDim;
    sub.tag = 101;
    [_scroll addSubview:sub];

    _dailyCard = [DailyCardView new];
    __weak typeof(self) ws = self;
    _dailyCard.onTap = ^(MJYaku *y) { [ws openYaku:y]; };
    [_scroll addSubview:_dailyCard];

    UILabel *featTitle = [UILabel new];
    featTitle.text = @"EXPLORE";
    featTitle.font = MJFontBold(13);
    featTitle.textColor = MJPurple;
    featTitle.tag = 102;
    [_scroll addSubview:featTitle];

    UICollectionViewFlowLayout *fl = [UICollectionViewFlowLayout new];
    fl.scrollDirection = UICollectionViewScrollDirectionVertical;
    fl.minimumInteritemSpacing = 10;
    fl.minimumLineSpacing = 10;
    _featureGrid = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:fl];
    _featureGrid.backgroundColor = UIColor.clearColor;
    _featureGrid.scrollEnabled = NO;
    _featureGrid.dataSource = self;
    _featureGrid.delegate   = self;
    _featureGrid.tag = 10;
    [_featureGrid registerClass:[FeatureCardCell class] forCellWithReuseIdentifier:@"fc"];
    [_scroll addSubview:_featureGrid];

    UILabel *recTitle = [UILabel new];
    recTitle.text = @"RECENTLY VIEWED";
    recTitle.font = MJFontBold(13);
    recTitle.textColor = MJPurple;
    recTitle.tag = 103;
    [_scroll addSubview:recTitle];

    UICollectionViewFlowLayout *rl = [UICollectionViewFlowLayout new];
    rl.scrollDirection = UICollectionViewScrollDirectionHorizontal;
    rl.minimumInteritemSpacing = 8;
    _recentRow = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:rl];
    _recentRow.backgroundColor = UIColor.clearColor;
    _recentRow.showsHorizontalScrollIndicator = NO;
    _recentRow.dataSource = self;
    _recentRow.delegate   = self;
    _recentRow.tag = 11;
    [_recentRow registerClass:[RecentCell class] forCellWithReuseIdentifier:@"rc"];
    [_scroll addSubview:_recentRow];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w   = self.view.bounds.size.width;
    CGFloat h   = self.view.bounds.size.height;
    CGFloat top = self.view.safeAreaInsets.top;
    CGFloat bot = self.view.safeAreaInsets.bottom;
    CGFloat pad = 16;

    _scroll.frame = CGRectMake(0, 0, w, h);

    // accumulate y inside scroll (offset by safeTop)
    CGFloat y = top + 20;

    UILabel *logo = (UILabel *)[_scroll viewWithTag:100];
    logo.frame = CGRectMake(pad, y, w - pad*2, 34);
    y += 38;

    UILabel *sub = (UILabel *)[_scroll viewWithTag:101];
    sub.frame = CGRectMake(pad, y, w - pad*2, 18);
    y += 26;

    // Daily card — height proportional to width
    CGFloat dailyH = MIN(w * 0.50, 200);
    _dailyCard.frame = CGRectMake(pad, y, w - pad*2, dailyH);
    y += dailyH + 18;

    UILabel *featTitle = (UILabel *)[_scroll viewWithTag:102];
    featTitle.frame = CGRectMake(pad, y, w - pad*2, 16);
    y += 22;

    // 2-column grid, 3 rows
    CGFloat gap   = 10;
    CGFloat cellW = (w - pad*2 - gap) / 2;
    CGFloat cellH = cellW * 0.85; // aspect ratio
    CGFloat gridH = cellH * 3 + gap * 2;
    UICollectionViewFlowLayout *fl = (id)_featureGrid.collectionViewLayout;
    fl.itemSize = CGSizeMake(cellW, cellH);
    _featureGrid.frame = CGRectMake(pad, y, w - pad*2, gridH);
    y += gridH + 20;

    UILabel *recTitle = (UILabel *)[_scroll viewWithTag:103];
    recTitle.frame = CGRectMake(pad, y, w - pad*2, 16);
    y += 22;

    CGFloat recentH = 56;
    UICollectionViewFlowLayout *rl = (id)_recentRow.collectionViewLayout;
    rl.itemSize = CGSizeMake(140, recentH);
    _recentRow.frame = CGRectMake(0, y, w, recentH);
    _recentRow.contentInset = UIEdgeInsetsMake(0, pad, 0, pad);
    y += recentH + bot + 20;

    _scroll.contentSize = CGSizeMake(w, y);
}

- (void)loadData {
    MJYaku *daily = [[MJVault shared] dailyYaku];
    [_dailyCard loadYaku:daily];
    _recentYaku = [[MJVault shared] recentViews];
    [_recentRow reloadData];
}

// ─── UICollectionView ────────────────────────────────────────────────────────

- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)section {
    if (cv.tag == 10) return _features.count;
    return _recentYaku.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)ip {
    if (cv.tag == 10) {
        FeatureCardCell *cell = [cv dequeueReusableCellWithReuseIdentifier:@"fc" forIndexPath:ip];
        [cell configure:_features[ip.item]];
        return cell;
    }
    RecentCell *cell = [cv dequeueReusableCellWithReuseIdentifier:@"rc" forIndexPath:ip];
    [cell configure:_recentYaku[ip.item]];
    return cell;
}

- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)ip {
    if (cv.tag == 10) [self openFeature:_features[ip.item].tag];
    else [self openYaku:_recentYaku[ip.item]];
}

- (void)openFeature:(NSInteger)tag {
    UIViewController *vc;
    switch (tag) {
        case 0: vc = [EncyclopediaVC new]; break;
        case 1: vc = [TenpaiVC new]; break;
        case 2: vc = [RulesVC new]; break;
        case 3: vc = [SearchVC new]; break;
        case 4: vc = [FavoritesVC new]; break;
        case 5: vc = [SettingsVC new]; break;
        default: return;
    }
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:vc animated:YES completion:nil];
}

- (void)openYaku:(MJYaku *)yaku {
    YakuDetailVC *vc = [[YakuDetailVC alloc] initWithYaku:yaku];
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:vc animated:YES completion:nil];
}

@end
