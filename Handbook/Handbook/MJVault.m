// MJVault.m

#import "MJVault.h"

static NSString *const kFavKey    = @"mj_favs";
static NSString *const kRecentKey = @"mj_recent";
static NSString *const kDailyKey  = @"mj_daily";
static NSString *const kLearnKey  = @"mj_learn";
static NSString *const kQuizTotal = @"mj_quiz_total";
static NSString *const kQuizRight = @"mj_quiz_right";

@interface MJVault ()
@property (nonatomic, strong) NSArray<MJYaku *> *cache;
@end

@implementation MJVault

+ (instancetype)shared {
    static MJVault *inst;
    static dispatch_once_t t;
    dispatch_once(&t, ^{ inst = [[MJVault alloc] initPrivate]; });
    return inst;
}

- (instancetype)initPrivate {
    self = [super init];
    [self loadCache];
    return self;
}

- (void)loadCache {
    NSURL *url = [[NSBundle mainBundle] URLForResource:@"yaku" withExtension:@"json"];
    if (!url) { _cache = @[]; return; }
    NSData *data = [NSData dataWithContentsOfURL:url];
    NSArray *raw = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    NSMutableArray *list = [NSMutableArray arrayWithCapacity:raw.count];
    for (NSDictionary *d in raw) {
        MJYaku *y = [MJYaku new];
        y.yakuID       = [d[@"id"] integerValue];
        y.nameEN       = d[@"nameEN"] ?: @"";
        y.nameCN       = d[@"nameCN"] ?: @"";
        y.nameJP       = d[@"nameJP"] ?: @"";
        y.romaji       = d[@"romaji"] ?: @"";
        y.region       = [d[@"region"] integerValue];
        y.hanClosed    = [d[@"hanClosed"] integerValue];
        y.hanOpen      = [d[@"hanOpen"] integerValue];
        y.yakuman      = [d[@"yakuman"] boolValue];
        y.closedOnly   = [d[@"closedOnly"] boolValue];
        y.difficulty   = [d[@"difficulty"] integerValue];
        y.descEN       = d[@"descEN"] ?: @"";
        y.descCN       = d[@"descCN"] ?: @"";
        y.exampleTiles = d[@"exampleTiles"] ?: @"";
        y.conditions   = d[@"conditions"] ?: @"[]";
        y.commonMistake = d[@"commonMistake"] ?: @"";
        y.aiExplain    = d[@"aiExplain"] ?: @"";
        y.tags         = d[@"tags"] ?: @[];
        [list addObject:y];
    }
    _cache = [list copy];
}

- (NSArray<MJYaku *> *)allYaku { return _cache; }

- (NSArray<MJYaku *> *)yakuForRegion:(MJRegion)region {
    return [_cache filteredArrayUsingPredicate:
            [NSPredicate predicateWithFormat:@"region == %ld", (long)region]];
}

- (nullable MJYaku *)yakuByID:(NSInteger)yakuID {
    for (MJYaku *y in _cache) if (y.yakuID == yakuID) return y;
    return nil;
}

- (NSArray<MJYaku *> *)searchYaku:(NSString *)query region:(MJRegion)region {
    NSString *q = [query lowercaseString];
    NSMutableArray *result = [NSMutableArray array];
    for (MJYaku *y in _cache) {
        if (region != -1 && y.region != region) continue;
        if ([y.nameEN.lowercaseString containsString:q] ||
            [y.nameCN containsString:query] ||
            [y.nameJP containsString:query] ||
            [y.romaji.lowercaseString containsString:q] ||
            [y.descEN.lowercaseString containsString:q]) {
            [result addObject:y];
        }
    }
    return result;
}

- (void)toggleFavorite:(NSInteger)yakuID {
    NSMutableArray *favs = [self rawFavs];
    NSNumber *n = @(yakuID);
    if ([favs containsObject:n]) [favs removeObject:n];
    else [favs addObject:n];
    [[NSUserDefaults standardUserDefaults] setObject:favs forKey:kFavKey];
}

- (BOOL)isFavorite:(NSInteger)yakuID {
    return [[self rawFavs] containsObject:@(yakuID)];
}

- (NSArray<MJYaku *> *)favorites {
    NSMutableArray *result = [NSMutableArray array];
    for (NSNumber *n in [self rawFavs]) {
        MJYaku *y = [self yakuByID:n.integerValue];
        if (y) [result addObject:y];
    }
    return result;
}

- (MJYaku *)dailyYaku {
    NSCalendar *cal = [NSCalendar currentCalendar];
    NSInteger day = [cal ordinalityOfUnit:NSCalendarUnitDay inUnit:NSCalendarUnitEra forDate:[NSDate date]];
    NSInteger idx = day % _cache.count;
    return _cache[idx];
}

- (void)recordView:(NSInteger)yakuID {
    NSMutableArray *recent = [[[NSUserDefaults standardUserDefaults] arrayForKey:kRecentKey] mutableCopy] ?: [NSMutableArray array];
    NSNumber *n = @(yakuID);
    [recent removeObject:n];
    [recent insertObject:n atIndex:0];
    if (recent.count > 20) [recent removeLastObject];
    [[NSUserDefaults standardUserDefaults] setObject:recent forKey:kRecentKey];
}

- (NSArray<MJYaku *> *)recentViews {
    NSArray *ids = [[NSUserDefaults standardUserDefaults] arrayForKey:kRecentKey] ?: @[];
    NSMutableArray *result = [NSMutableArray array];
    for (NSNumber *n in ids) {
        MJYaku *y = [self yakuByID:n.integerValue];
        if (y) [result addObject:y];
    }
    return result;
}

- (NSMutableArray *)rawFavs {
    return [[[NSUserDefaults standardUserDefaults] arrayForKey:kFavKey] mutableCopy] ?: [NSMutableArray array];
}

// ─── Learning status ──────────────────────────────────────────────────────────

- (NSInteger)learningStatusForYaku:(NSInteger)yakuID {
    NSDictionary *d = [[NSUserDefaults standardUserDefaults] dictionaryForKey:kLearnKey] ?: @{};
    return [d[[NSString stringWithFormat:@"%ld", (long)yakuID]] integerValue];
}

- (void)setLearningStatus:(NSInteger)status forYaku:(NSInteger)yakuID {
    NSMutableDictionary *d = [([[NSUserDefaults standardUserDefaults] dictionaryForKey:kLearnKey] ?: @{}) mutableCopy];
    d[[NSString stringWithFormat:@"%ld", (long)yakuID]] = @(status);
    [[NSUserDefaults standardUserDefaults] setObject:d forKey:kLearnKey];
}

- (NSArray<MJYaku *> *)yakuForRegion:(MJRegion)region learningStatus:(NSInteger)status {
    NSArray *base = [self yakuForRegion:region];
    if (status < 0) return base;
    NSMutableArray *result = [NSMutableArray array];
    for (MJYaku *y in base) {
        if ([self learningStatusForYaku:y.yakuID] == status) [result addObject:y];
    }
    return result;
}

// ─── Quiz stats ───────────────────────────────────────────────────────────────

- (NSInteger)quizTotal   { return [[NSUserDefaults standardUserDefaults] integerForKey:kQuizTotal]; }
- (NSInteger)quizCorrect { return [[NSUserDefaults standardUserDefaults] integerForKey:kQuizRight]; }

- (void)recordQuizResult:(BOOL)correct {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:[ud integerForKey:kQuizTotal] + 1 forKey:kQuizTotal];
    if (correct) [ud setInteger:[ud integerForKey:kQuizRight] + 1 forKey:kQuizRight];
}

- (void)resetQuizStats {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:0 forKey:kQuizTotal];
    [ud setInteger:0 forKey:kQuizRight];
}

@end
