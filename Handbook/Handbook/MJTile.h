// MJTile.h — single mahjong tile model

#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, MJSuit) {
    MJSuitMan = 0,   // characters suit
    MJSuitPin,       // circles suit
    MJSuitSou,       // bamboo suit
    MJSuitHonor,     // honor tiles
};

NS_ASSUME_NONNULL_BEGIN

@interface MJTile : NSObject <NSCopying>

@property (nonatomic) MJSuit suit;
@property (nonatomic) NSInteger number; // 1-9 for suits, 1-7 for honor
@property (nonatomic, getter=isRed) BOOL red; // red five

+ (instancetype)tileWithSuit:(MJSuit)suit number:(NSInteger)number;
+ (instancetype)tileWithSuit:(MJSuit)suit number:(NSInteger)number red:(BOOL)red;

// e.g. "1m", "5p", "7z"
+ (nullable instancetype)tileFromCode:(NSString *)code;
+ (NSArray<MJTile *> *)tilesFromString:(NSString *)str; // "123m456p789s1z1z1z"

- (NSString *)code;
- (NSString *)displayName;
- (NSString *)suitSymbol; // suit symbol used on tile faces
- (NSComparisonResult)compare:(MJTile *)other;

@end

NS_ASSUME_NONNULL_END
