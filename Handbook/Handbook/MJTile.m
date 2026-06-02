// MJTile.m

#import "MJTile.h"

static NSString *const kHonorNames[] = {
    @"", @"East", @"South", @"West", @"North",
    @"Haku", @"Hatsu", @"Chun"
};

@implementation MJTile

+ (instancetype)tileWithSuit:(MJSuit)suit number:(NSInteger)number {
    return [self tileWithSuit:suit number:number red:NO];
}

+ (instancetype)tileWithSuit:(MJSuit)suit number:(NSInteger)number red:(BOOL)red {
    MJTile *t = [MJTile new];
    t.suit = suit; t.number = number; t.red = red;
    return t;
}

+ (nullable instancetype)tileFromCode:(NSString *)code {
    if (code.length < 2) return nil;
    NSString *numStr = [code substringToIndex:code.length - 1];
    NSString *suitStr = [code substringFromIndex:code.length - 1];
    NSInteger num = numStr.integerValue;
    MJSuit suit;
    if ([suitStr isEqualToString:@"m"]) suit = MJSuitMan;
    else if ([suitStr isEqualToString:@"p"]) suit = MJSuitPin;
    else if ([suitStr isEqualToString:@"s"]) suit = MJSuitSou;
    else if ([suitStr isEqualToString:@"z"]) suit = MJSuitHonor;
    else return nil;
    return [self tileWithSuit:suit number:num];
}

+ (NSArray<MJTile *> *)tilesFromString:(NSString *)str {
    NSMutableArray *result = [NSMutableArray array];
    NSMutableString *nums = [NSMutableString string];
    for (NSInteger i = 0; i < (NSInteger)str.length; i++) {
        unichar c = [str characterAtIndex:i];
        if (c >= '0' && c <= '9') {
            [nums appendFormat:@"%C", c];
        } else {
            MJSuit suit;
            if (c == 'm') suit = MJSuitMan;
            else if (c == 'p') suit = MJSuitPin;
            else if (c == 's') suit = MJSuitSou;
            else if (c == 'z') suit = MJSuitHonor;
            else { [nums setString:@""]; continue; }
            for (NSInteger j = 0; j < (NSInteger)nums.length; j++) {
                NSInteger n = [[nums substringWithRange:NSMakeRange(j, 1)] integerValue];
                [result addObject:[MJTile tileWithSuit:suit number:n]];
            }
            [nums setString:@""];
        }
    }
    return result;
}

- (NSString *)code {
    NSString *suitChar = @[@"m",@"p",@"s",@"z"][self.suit];
    return [NSString stringWithFormat:@"%ld%@", (long)self.number, suitChar];
}

- (NSString *)displayName {
    if (self.suit == MJSuitHonor) {
        if (self.number >= 1 && self.number <= 7)
            return kHonorNames[self.number];
        return @"?";
    }
    NSString *suitName = @[@"Man",@"Pin",@"Sou"][self.suit];
    return [NSString stringWithFormat:@"%ld%@", (long)self.number, suitName];
}

- (NSString *)suitSymbol {
    return @[@"万",@"饼",@"索",@"字"][self.suit];
}

- (NSComparisonResult)compare:(MJTile *)other {
    if (self.suit != other.suit) return self.suit < other.suit ? NSOrderedAscending : NSOrderedDescending;
    if (self.number != other.number) return self.number < other.number ? NSOrderedAscending : NSOrderedDescending;
    return NSOrderedSame;
}

- (id)copyWithZone:(nullable NSZone *)zone {
    return [MJTile tileWithSuit:self.suit number:self.number red:self.red];
}

- (BOOL)isEqual:(id)object {
    if (![object isKindOfClass:[MJTile class]]) return NO;
    MJTile *o = object;
    return self.suit == o.suit && self.number == o.number;
}

- (NSUInteger)hash {
    return self.suit * 100 + self.number;
}

@end
