// MJTileView.h — renders a single mahjong tile

#import <UIKit/UIKit.h>
#import "MJTile.h"

typedef NS_ENUM(NSInteger, MJTileSize) {
    MJTileSizeSmall  = 0,  // 24pt wide
    MJTileSizeMedium = 1,  // 36pt wide
    MJTileSizeLarge  = 2,  // 52pt wide
};

NS_ASSUME_NONNULL_BEGIN

@interface MJTileView : UIView

@property (nonatomic, strong, nullable) MJTile *tile;
@property (nonatomic) MJTileSize tileSize;
@property (nonatomic, getter=isHighlighted) BOOL highlighted;
@property (nonatomic, getter=isFaceDown) BOOL faceDown;

+ (instancetype)viewWithTile:(nullable MJTile *)tile size:(MJTileSize)size;
+ (CGSize)sizeForTileSize:(MJTileSize)ts;

- (void)flipReveal; // face-down → face-up animation

@end

// Horizontal row of tiles
@interface MJTileRowView : UIView

- (void)setTiles:(NSArray<MJTile *> *)tiles size:(MJTileSize)ts;
- (void)highlightTilesAtIndexes:(NSIndexSet *)indexes;
- (void)animateRevealWithDelay:(NSTimeInterval)delay;

@end

NS_ASSUME_NONNULL_END
