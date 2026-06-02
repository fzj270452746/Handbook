// RulesVC.m — rules center with region tabs and expandable sections

#import "RulesVC.h"
#import "MJTheme.h"

// ─── Rule entry ───────────────────────────────────────────────────────────────

@interface RuleEntry : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *body;
@property (nonatomic, copy) NSString *jpNote;
@property (nonatomic, copy) NSString *cnNote;
@property (nonatomic, copy) NSString *hkNote;
@property (nonatomic, copy) NSString *twNote;
+ (instancetype)title:(NSString *)t body:(NSString *)b jp:(NSString *)jp cn:(NSString *)cn hk:(NSString *)hk tw:(NSString *)tw;
@end

@implementation RuleEntry
+ (instancetype)title:(NSString *)t body:(NSString *)b jp:(NSString *)jp cn:(NSString *)cn hk:(NSString *)hk tw:(NSString *)tw {
    RuleEntry *e = [RuleEntry new];
    e.title = t; e.body = b; e.jpNote = jp; e.cnNote = cn; e.hkNote = hk; e.twNote = tw;
    return e;
}
@end

// ─── Rule section ─────────────────────────────────────────────────────────────

@interface RuleSection : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, strong) NSArray<RuleEntry *> *entries;
@end

@implementation RuleSection
@end

// ─── Expandable cell ──────────────────────────────────────────────────────────

@interface RuleCell : UITableViewCell
- (void)configure:(RuleEntry *)entry region:(NSInteger)region expanded:(BOOL)expanded;
+ (CGFloat)heightForEntry:(RuleEntry *)entry region:(NSInteger)region expanded:(BOOL)expanded width:(CGFloat)w;
@end

@implementation RuleCell {
    UILabel *_titleLabel;
    UILabel *_bodyLabel;
    UILabel *_noteLabel;
    UILabel *_chevron;
    UIView  *_separator;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    self.backgroundColor = UIColor.clearColor;
    self.selectionStyle  = UITableViewCellSelectionStyleNone;

    _titleLabel = [UILabel new];
    _titleLabel.font = MJFontMedium(17);
    _titleLabel.textColor = MJIvory;
    [self.contentView addSubview:_titleLabel];

    _bodyLabel = [UILabel new];
    _bodyLabel.font = MJFont(15);
    _bodyLabel.textColor = MJIvoryDim;
    _bodyLabel.numberOfLines = 0;
    [self.contentView addSubview:_bodyLabel];

    _noteLabel = [UILabel new];
    _noteLabel.font = MJFontMedium(14);
    _noteLabel.textColor = MJTeal;
    _noteLabel.numberOfLines = 0;
    [self.contentView addSubview:_noteLabel];

    _chevron = [UILabel new];
    _chevron.font = MJFont(12);
    _chevron.textColor = MJPurple;
    [self.contentView addSubview:_chevron];

    _separator = [UIView new];
    _separator.backgroundColor = MJSeparator;
    [self.contentView addSubview:_separator];

    return self;
}

- (void)configure:(RuleEntry *)entry region:(NSInteger)region expanded:(BOOL)expanded {
    _titleLabel.text = entry.title;
    _bodyLabel.text  = expanded ? entry.body : @"";
    _chevron.text    = expanded ? @"▲" : @"▼";

    NSArray *notes = @[entry.jpNote ?: @"", entry.cnNote ?: @"", entry.hkNote ?: @"", entry.twNote ?: @""];
    NSString *note = notes[MIN(region, 3)];
    _noteLabel.text = (expanded && note.length) ? [NSString stringWithFormat:@"Note: %@", note] : @"";
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat pad = 16;
    _titleLabel.frame = CGRectMake(pad, 12, w - pad*2 - 20, 20);
    _chevron.frame    = CGRectMake(w - pad - 16, 14, 16, 16);

    CGSize bodySize = [_bodyLabel sizeThatFits:CGSizeMake(w - pad*2, CGFLOAT_MAX)];
    _bodyLabel.frame = CGRectMake(pad, 36, w - pad*2, bodySize.height);

    CGSize noteSize = [_noteLabel sizeThatFits:CGSizeMake(w - pad*2, CGFLOAT_MAX)];
    _noteLabel.frame = CGRectMake(pad, 36 + bodySize.height + 6, w - pad*2, noteSize.height);

    _separator.frame = CGRectMake(pad, self.contentView.bounds.size.height - 1, w - pad*2, 1);
}

+ (CGFloat)heightForEntry:(RuleEntry *)entry region:(NSInteger)region expanded:(BOOL)expanded width:(CGFloat)w {
    if (!expanded) return 44;
    CGFloat pad = 16;
    CGSize bodySize = [entry.body boundingRectWithSize:CGSizeMake(w - pad*2, CGFLOAT_MAX)
                                               options:NSStringDrawingUsesLineFragmentOrigin
                                            attributes:@{NSFontAttributeName: MJFont(15)}
                                               context:nil].size;
    NSArray *notes = @[entry.jpNote ?: @"", entry.cnNote ?: @"", entry.hkNote ?: @"", entry.twNote ?: @""];
    NSString *note = notes[MIN(region, 3)];
    CGFloat noteH = 0;
    if (note.length) {
        CGSize ns = [note boundingRectWithSize:CGSizeMake(w - pad*2, CGFLOAT_MAX)
                                       options:NSStringDrawingUsesLineFragmentOrigin
                                    attributes:@{NSFontAttributeName: MJFontMedium(14)}
                                       context:nil].size;
        noteH = ns.height + 6;
    }
    return 36 + bodySize.height + noteH + 16;
}

@end

// ─── Section header ───────────────────────────────────────────────────────────

@interface SectionHeaderView : UITableViewHeaderFooterView
- (void)configure:(NSString *)title;
@end

@implementation SectionHeaderView {
    UILabel *_label;
    UIView  *_line;
}

- (instancetype)initWithReuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithReuseIdentifier:reuseIdentifier];
    self.contentView.backgroundColor = MJDark;

    _line = [UIView new];
    _line.backgroundColor = MJPurple;
    [self.contentView addSubview:_line];

    _label = [UILabel new];
    _label.font = MJFontBold(14);
    _label.textColor = MJPurple;
    [self.contentView addSubview:_label];
    return self;
}

- (void)configure:(NSString *)title {
    _label.text = title;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.contentView.bounds.size.width;
    CGFloat h = self.contentView.bounds.size.height;
    _line.frame  = CGRectMake(16, h - 1, w - 32, 1);
    _label.frame = CGRectMake(16, 0, w - 32, h);
}

@end

// ─── RulesVC ──────────────────────────────────────────────────────────────────

@interface RulesVC () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *table;
@property (nonatomic, strong) NSArray<RuleSection *> *sections;
@property (nonatomic, strong) NSMutableSet<NSIndexPath *> *expanded;
@property (nonatomic) NSInteger region;
@end

@implementation RulesVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MJDark;
    _region = 0;
    _expanded = [NSMutableSet set];
    [self buildData];
    [self buildUI];
}

- (void)buildData {
    RuleSection *basic = [RuleSection new];
    basic.name = @"BASIC RULES";
    basic.entries = @[
        [RuleEntry title:@"Hand Structure" body:@"A winning hand consists of 4 sets (sequences or triplets) and 1 pair, totaling 14 tiles. Special hands like Seven Pairs (7 pairs) and Kokushi (13 orphans) are exceptions." jp:@"Standard 4-mentsu + 1 jantai" cn:@"4 sets + 1 pair, 16 fan minimum" hk:@"4 sets + 1 pair, 3 fan minimum" tw:@"4 sets + 1 pair, flower tiles add points"],
        [RuleEntry title:@"Sequences (Chi)" body:@"Three consecutive tiles of the same suit. Example: 1-2-3 of Man. You can call chi from the player to your left only." jp:@"Can only call from left player" cn:@"Can call from any player" hk:@"Can call from any player" tw:@"Can call from any player"],
        [RuleEntry title:@"Triplets (Pon)" body:@"Three identical tiles. You can call pon from any player. Calling pon opens your hand." jp:@"Opens hand, loses closed-only yaku" cn:@"Opens hand" hk:@"Opens hand" tw:@"Opens hand"],
        [RuleEntry title:@"Quads (Kan)" body:@"Four identical tiles. Calling kan draws an extra tile from the dead wall. Closed kan keeps the hand closed." jp:@"Closed kan keeps hand closed" cn:@"Closed kan keeps hand closed" hk:@"Closed kan keeps hand closed" tw:@"Closed kan keeps hand closed"],
    ];

    RuleSection *riichi = [RuleSection new];
    riichi.name = @"RIICHI RULES (JP)";
    riichi.entries = @[
        [RuleEntry title:@"Declaring Riichi" body:@"Pay 1000 points, place a riichi stick, and discard face-down. Your hand is locked — you cannot change it." jp:@"Must have 1000+ points to declare" cn:@"Not applicable" hk:@"Not applicable" tw:@"Not applicable"],
        [RuleEntry title:@"Ippatsu" body:@"Win within one full round after declaring riichi, before any calls are made. Scores 1 extra han." jp:@"Resets if any player calls" cn:@"Not applicable" hk:@"Not applicable" tw:@"Not applicable"],
        [RuleEntry title:@"Furiten" body:@"If any of your winning tiles is in your discard pile, you are in furiten and cannot win by ron. You can still win by tsumo." jp:@"Temporary furiten resets each turn" cn:@"Not applicable" hk:@"Not applicable" tw:@"Not applicable"],
    ];

    RuleSection *scoring = [RuleSection new];
    scoring.name = @"SCORING";
    scoring.entries = @[
        [RuleEntry title:@"Han & Fu (JP)" body:@"Japanese mahjong uses han (multiplier) and fu (base points). Points = fu × 2^(han+2). Dealer pays/receives more." jp:@"Dealer pays 1.5x" cn:@"Not applicable — uses fan system" hk:@"Uses fan system" tw:@"Uses fan system"],
        [RuleEntry title:@"Fan System (CN/HK)" body:@"Chinese and HK mahjong use a fan system. Each yaku has a fixed fan value. Minimum fan required to win." jp:@"Not applicable" cn:@"Minimum 8 fan to win" hk:@"Minimum 3 fan to win" tw:@"Minimum 1 fan to win"],
        [RuleEntry title:@"Dealer Rotation" body:@"The dealer (East) rotates after each hand. A dealer who wins or causes a draw stays as dealer (renchan)." jp:@"Dealer stays on win or draw" cn:@"Dealer stays on win" hk:@"Dealer stays on win" tw:@"Dealer stays on win"],
    ];

    RuleSection *special = [RuleSection new];
    special.name = @"SPECIAL RULES";
    special.entries = @[
        [RuleEntry title:@"Exhaustive Draw" body:@"If the wall runs out before anyone wins, the hand is a draw. Players in tenpai may receive points from those not in tenpai." jp:@"Tenpai players receive 3000 total" cn:@"No payment on draw" hk:@"No payment on draw" tw:@"No payment on draw"],
        [RuleEntry title:@"Chombo (Penalty)" body:@"Illegal actions (false win, illegal discard after riichi) result in a penalty. The offending player pays all others." jp:@"Pay mangan to all players" cn:@"Varies by house rules" hk:@"Varies by house rules" tw:@"Varies by house rules"],
        [RuleEntry title:@"Dora" body:@"Bonus tiles that add 1 han each. The dora indicator is flipped at the start; the next tile in sequence is the dora." jp:@"Ura-dora revealed after riichi win" cn:@"No dora system" hk:@"No dora system" tw:@"No dora system"],
    ];

    _sections = @[basic, riichi, scoring, special];
}

- (void)buildUI {
    UIButton *back = [UIButton buttonWithType:UIButtonTypeCustom];
    [back setTitle:@"← Back" forState:UIControlStateNormal];
    back.titleLabel.font = MJFontMedium(15);
    [back setTitleColor:MJPurple forState:UIControlStateNormal];
    [back addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    back.tag = 500;
    [self.view addSubview:back];

    UILabel *title = [UILabel new];
    title.text = @"Rules";
    title.font = MJFontBold(20);
    title.textColor = MJIvory;
    title.textAlignment = NSTextAlignmentCenter;
    title.tag = 501;
    [self.view addSubview:title];

    // Region tabs
    NSArray *regionNames = @[@"Japan", @"China", @"HK", @"Taiwan"];
    UIScrollView *tabScroll = [UIScrollView new];
    tabScroll.showsHorizontalScrollIndicator = NO;
    tabScroll.tag = 510;
    [self.view addSubview:tabScroll];

    CGFloat tabX = 8;
    for (NSInteger i = 0; i < 4; i++) {
        UIButton *tab = [UIButton buttonWithType:UIButtonTypeCustom];
        [tab setTitle:regionNames[i] forState:UIControlStateNormal];
        tab.titleLabel.font = MJFontMedium(15);
        [tab setTitleColor:MJIvoryDim forState:UIControlStateNormal];
        [tab setTitleColor:[UIColor whiteColor] forState:UIControlStateSelected];
        tab.backgroundColor = i == 0 ? MJPurple : [MJPurple colorWithAlphaComponent:0.10];
        tab.layer.cornerRadius = 8;
        tab.tag = 520 + i;
        [tab addTarget:self action:@selector(regionTap:) forControlEvents:UIControlEventTouchUpInside];
        CGFloat tw = 72;
        tab.frame = CGRectMake(tabX, 4, tw, 30);
        tabX += tw + 6;
        [tabScroll addSubview:tab];
    }
    tabScroll.contentSize = CGSizeMake(tabX + 8, 38);

    _table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    _table.backgroundColor = UIColor.clearColor;
    _table.separatorStyle  = UITableViewCellSeparatorStyleNone;
    _table.dataSource = self;
    _table.delegate   = self;
    [_table registerClass:[RuleCell class] forCellReuseIdentifier:@"rc"];
    [_table registerClass:[SectionHeaderView class] forHeaderFooterViewReuseIdentifier:@"sh"];
    [self.view addSubview:_table];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat w = self.view.bounds.size.width;
    CGFloat safeTop = self.view.safeAreaInsets.top;
    CGFloat pad = 16;

    UIButton *back = (UIButton *)[self.view viewWithTag:500];
    back.frame = CGRectMake(pad, safeTop + 12, 80, 28);
    UILabel *title = (UILabel *)[self.view viewWithTag:501];
    title.frame = CGRectMake(0, safeTop + 14, w, 24);

    UIScrollView *tabScroll = (UIScrollView *)[self.view viewWithTag:510];
    tabScroll.frame = CGRectMake(0, safeTop + 50, w, 38);

    _table.frame = CGRectMake(0, safeTop + 96, w, self.view.bounds.size.height - safeTop - 96);
}

- (void)regionTap:(UIButton *)b {
    _region = b.tag - 520;
    for (NSInteger i = 0; i < 4; i++) {
        UIButton *tab = (UIButton *)[[self.view viewWithTag:510] viewWithTag:520 + i];
        tab.selected = (i == _region);
        tab.backgroundColor = (i == _region) ? MJPurple : [MJPurple colorWithAlphaComponent:0.10];
        [tab setTitleColor:(i == _region) ? [UIColor whiteColor] : MJIvoryDim forState:UIControlStateNormal];
    }
    [_table reloadData];
}

- (void)goBack { [self dismissViewControllerAnimated:YES completion:nil]; }

// ─── TableView ───────────────────────────────────────────────────────────────

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return _sections.count; }

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)section {
    return _sections[section].entries.count;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    RuleCell *cell = [tv dequeueReusableCellWithIdentifier:@"rc" forIndexPath:ip];
    BOOL exp = [_expanded containsObject:ip];
    [cell configure:_sections[ip.section].entries[ip.row] region:_region expanded:exp];
    return cell;
}

- (CGFloat)tableView:(UITableView *)tv heightForRowAtIndexPath:(NSIndexPath *)ip {
    BOOL exp = [_expanded containsObject:ip];
    return [RuleCell heightForEntry:_sections[ip.section].entries[ip.row] region:_region expanded:exp width:tv.bounds.size.width];
}

- (UIView *)tableView:(UITableView *)tv viewForHeaderInSection:(NSInteger)section {
    SectionHeaderView *h = [tv dequeueReusableHeaderFooterViewWithIdentifier:@"sh"];
    [h configure:_sections[section].name];
    return h;
}

- (CGFloat)tableView:(UITableView *)tv heightForHeaderInSection:(NSInteger)section { return 36; }

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    if ([_expanded containsObject:ip]) [_expanded removeObject:ip];
    else [_expanded addObject:ip];
    [tv reloadRowsAtIndexPaths:@[ip] withRowAnimation:UITableViewRowAnimationAutomatic];
}

@end
