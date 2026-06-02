// TenpaiEngine.m — shanten calculation using standard algorithm

#import "TenpaiEngine.h"

@implementation TenpaiResult
@end

// ─── Tile encoding ────────────────────────────────────────────────────────────
// man=0-8, pin=9-17, sou=18-26, honor=27-33

static NSInteger tileIndex(MJTile *t) {
    if (t.suit == MJSuitHonor) return 27 + t.number - 1;
    return t.suit * 9 + t.number - 1;
}

static MJTile *tileFromIndex(NSInteger idx) {
    if (idx >= 27) return [MJTile tileWithSuit:MJSuitHonor number:idx - 27 + 1];
    MJSuit suit = (MJSuit)(idx / 9);
    NSInteger num = idx % 9 + 1;
    return [MJTile tileWithSuit:suit number:num];
}

// ─── Shanten core ─────────────────────────────────────────────────────────────

static int shantenNormal(int counts[34], int sets, int pairs, int partial) {
    int best = 8 - sets * 2 - partial - pairs;
    for (int i = 0; i < 34; i++) {
        if (counts[i] >= 3) {
            counts[i] -= 3;
            int v = shantenNormal(counts, sets+1, pairs, partial);
            if (v < best) best = v;
            counts[i] += 3;
        }
        if (i < 27) {
            int suit = i / 9, num = i % 9;
            if (num <= 6 && counts[i] > 0 && counts[i+1] > 0 && counts[i+2] > 0) {
                counts[i]--; counts[i+1]--; counts[i+2]--;
                int v = shantenNormal(counts, sets+1, pairs, partial);
                if (v < best) best = v;
                counts[i]++; counts[i+1]++; counts[i+2]++;
            }
        }
    }
    for (int i = 0; i < 34; i++) {
        if (counts[i] >= 2 && pairs == 0) {
            counts[i] -= 2;
            int v = shantenNormal(counts, sets, 1, partial);
            if (v < best) best = v;
            counts[i] += 2;
        }
        if (counts[i] >= 2 && partial == 0) {
            counts[i] -= 2;
            int v = shantenNormal(counts, sets, pairs, 1);
            if (v < best) best = v;
            counts[i] += 2;
        }
        if (i < 27 && i % 9 <= 7 && counts[i] > 0 && counts[i+1] > 0 && partial == 0) {
            counts[i]--; counts[i+1]--;
            int v = shantenNormal(counts, sets, pairs, 1);
            if (v < best) best = v;
            counts[i]++; counts[i+1]++;
        }
        if (i < 27 && i % 9 <= 6 && counts[i] > 0 && counts[i+2] > 0 && partial == 0) {
            counts[i]--; counts[i+2]--;
            int v = shantenNormal(counts, sets, pairs, 1);
            if (v < best) best = v;
            counts[i]++; counts[i+2]++;
        }
    }
    return best;
}

static int shantenChiitoi(int counts[34]) {
    int pairs = 0;
    for (int i = 0; i < 34; i++) if (counts[i] >= 2) pairs++;
    return 6 - pairs;
}

static int shantenKokushi(int counts[34]) {
    int terminals[] = {0,8,9,17,18,26,27,28,29,30,31,32,33};
    int unique = 0, hasPair = 0;
    for (int i = 0; i < 13; i++) {
        if (counts[terminals[i]] > 0) unique++;
        if (counts[terminals[i]] >= 2) hasPair = 1;
    }
    return 13 - unique - hasPair;
}

static int computeShanten(int counts[34]) {
    int a = shantenNormal(counts, 0, 0, 0);
    int b = shantenChiitoi(counts);
    int c = shantenKokushi(counts);
    return MIN(a, MIN(b, c));
}

// ─── TenpaiEngine ─────────────────────────────────────────────────────────────

@implementation TenpaiEngine

+ (TenpaiResult *)analyze:(NSArray<MJTile *> *)hand {
    TenpaiResult *r = [TenpaiResult new];

    int counts[34] = {0};
    for (MJTile *t in hand) counts[tileIndex(t)]++;

    r.shanten = computeShanten(counts);

    // Find wait tiles (tiles that reduce shanten when added)
    NSMutableArray<MJTile *> *waits = [NSMutableArray array];
    if (r.shanten <= 0) {
        for (int i = 0; i < 34; i++) {
            if (counts[i] >= 4) continue;
            counts[i]++;
            int s = computeShanten(counts);
            counts[i]--;
            if (s < r.shanten) [waits addObject:tileFromIndex(i)];
        }
    }
    r.waitTiles = waits;

    // Find best discards (tiles whose removal improves or maintains shanten)
    NSMutableArray<MJTile *> *discards = [NSMutableArray array];
    if (hand.count == 14) {
        int best = 8;
        for (int i = 0; i < 34; i++) {
            if (counts[i] == 0) continue;
            counts[i]--;
            int s = computeShanten(counts);
            counts[i]++;
            if (s < best) best = s;
        }
        for (int i = 0; i < 34; i++) {
            if (counts[i] == 0) continue;
            counts[i]--;
            int s = computeShanten(counts);
            counts[i]++;
            if (s == best) [discards addObject:tileFromIndex(i)];
        }
    }
    r.bestDiscards = discards;

    if (r.shanten == -1) r.summary = @"Tenpai! Ready to win.";
    else if (r.shanten == 0) r.summary = @"1 tile away from tenpai.";
    else r.summary = [NSString stringWithFormat:@"%ld tiles away from tenpai.", (long)(r.shanten + 1)];

    return r;
}

+ (BOOL)isWin:(NSArray<MJTile *> *)hand {
    if (hand.count != 14) return NO;
    int counts[34] = {0};
    for (MJTile *t in hand) counts[tileIndex(t)]++;
    return computeShanten(counts) == -1;
}

// ─── Random tenpai hand generator ────────────────────────────────────────────

+ (NSArray<MJTile *> *)randomTenpaiHandWithDifficulty:(NSInteger)difficulty {
    for (int attempt = 0; attempt < 200; attempt++) {
        NSArray *hand = [self attemptHandWithDifficulty:difficulty];
        if (hand) return hand;
    }
    // Guaranteed fallback
    return [MJTile tilesFromString:@"123m456m789m11m23m"];
}

+ (NSArray<MJTile *> *)attemptHandWithDifficulty:(NSInteger)difficulty {
    int counts[34] = {0};
    NSMutableArray *tiles = [NSMutableArray array];

    // Choose how many suits to use
    NSInteger numSuits = (difficulty == 0) ? 1 : (difficulty == 1) ? 2 : 3;
    NSMutableArray *suits = [NSMutableArray array];
    NSMutableArray *pool = [@[@0, @1, @2] mutableCopy]; // man/pin/sou
    for (NSInteger i = 0; i < numSuits; i++) {
        NSInteger pick = arc4random_uniform((uint32_t)pool.count);
        [suits addObject:pool[pick]];
        [pool removeObjectAtIndex:pick];
    }
    // Hard mode can include honors
    if (difficulty == 2 && arc4random_uniform(3) == 0) [suits addObject:@3];

    // Build 4 sets
    for (int s = 0; s < 4; s++) {
        MJSuit suit = (MJSuit)[suits[arc4random_uniform((uint32_t)suits.count)] integerValue];
        BOOL useTrip = (suit == MJSuitHonor) || (arc4random_uniform(3) == 0 && difficulty > 0);

        if (useTrip) {
            NSInteger maxN = (suit == MJSuitHonor) ? 7 : 9;
            NSInteger n = arc4random_uniform((uint32_t)maxN) + 1;
            NSInteger idx = (suit == MJSuitHonor) ? 27 + n - 1 : suit * 9 + n - 1;
            if (counts[idx] + 3 > 4) return nil;
            counts[idx] += 3;
            for (int i = 0; i < 3; i++) [tiles addObject:[MJTile tileWithSuit:suit number:n]];
        } else {
            NSInteger start = arc4random_uniform(7) + 1;
            NSInteger i0 = suit * 9 + start - 1;
            if (counts[i0]+1 > 4 || counts[i0+1]+1 > 4 || counts[i0+2]+1 > 4) return nil;
            counts[i0]++; counts[i0+1]++; counts[i0+2]++;
            for (NSInteger n = start; n <= start+2; n++)
                [tiles addObject:[MJTile tileWithSuit:suit number:n]];
        }
    }
    if (tiles.count != 12) return nil;

    // Add pair
    MJSuit pSuit = (MJSuit)[suits[arc4random_uniform((uint32_t)suits.count)] integerValue];
    NSInteger maxN = (pSuit == MJSuitHonor) ? 7 : 9;
    NSInteger pN = arc4random_uniform((uint32_t)maxN) + 1;
    NSInteger pIdx = (pSuit == MJSuitHonor) ? 27 + pN - 1 : pSuit * 9 + pN - 1;
    if (counts[pIdx] + 2 > 4) return nil;
    [tiles addObject:[MJTile tileWithSuit:pSuit number:pN]];
    [tiles addObject:[MJTile tileWithSuit:pSuit number:pN]];

    if (![self isWin:tiles]) return nil;

    // Remove one tile to create tenpai
    NSInteger removeIdx = arc4random_uniform((uint32_t)tiles.count);
    NSMutableArray *tenpai = [tiles mutableCopy];
    [tenpai removeObjectAtIndex:removeIdx];

    TenpaiResult *r = [self analyze:tenpai];
    if (r.shanten != 0 || r.waitTiles.count == 0) return nil;
    return tenpai;
}

@end
