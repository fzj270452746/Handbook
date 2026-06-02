// TenpaiEngine.h — tenpai analysis (shanten number, waits, best discard)

#import <Foundation/Foundation.h>
#import "MJTile.h"

NS_ASSUME_NONNULL_BEGIN

@interface TenpaiResult : NSObject
@property (nonatomic) NSInteger shanten;          // -1 = tenpai, 0 = 1-away, etc.
@property (nonatomic, strong) NSArray<MJTile *> *waitTiles;
@property (nonatomic, strong) NSArray<MJTile *> *bestDiscards;
@property (nonatomic, copy)   NSString *summary;
@end

@interface TenpaiEngine : NSObject

// Analyze a 13-tile hand (or 14-tile to check win)
+ (TenpaiResult *)analyze:(NSArray<MJTile *> *)hand;

// Check if 14-tile hand is a complete win
+ (BOOL)isWin:(NSArray<MJTile *> *)hand;

// Generate a random 13-tile tenpai hand. difficulty: 0=easy, 1=medium, 2=hard
+ (NSArray<MJTile *> *)randomTenpaiHandWithDifficulty:(NSInteger)difficulty;

@end

NS_ASSUME_NONNULL_END
