// MJYaku.h — yaku model

#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, MJRegion) {
    MJRegionJP = 0,   // Japanese mahjong
    MJRegionCN,       // Chinese official rules
    MJRegionHK,       // Hong Kong mahjong
    MJRegionTW,       // Taiwanese mahjong
};

typedef NS_ENUM(NSInteger, MJDifficulty) {
    MJDifficultyBeginner = 0,
    MJDifficultyIntermediate,
    MJDifficultyAdvanced,
};

NS_ASSUME_NONNULL_BEGIN

@interface MJYaku : NSObject

@property (nonatomic) NSInteger yakuID;
@property (nonatomic, copy) NSString *nameEN;
@property (nonatomic, copy) NSString *nameCN;
@property (nonatomic, copy) NSString *nameJP;
@property (nonatomic, copy) NSString *romaji;
@property (nonatomic) MJRegion region;
@property (nonatomic) NSInteger hanClosed;   // closed-hand han value
@property (nonatomic) NSInteger hanOpen;     // open-hand han value (-1 = cannot be open)
@property (nonatomic, getter=isYakuman) BOOL yakuman;
@property (nonatomic, getter=isClosedOnly) BOOL closedOnly;
@property (nonatomic) MJDifficulty difficulty;
@property (nonatomic, copy) NSString *descEN;
@property (nonatomic, copy) NSString *descCN;
@property (nonatomic, copy) NSString *exampleTiles; // e.g. "123m456p789s11z22z"
@property (nonatomic, copy) NSString *conditions;   // JSON-encoded condition list
@property (nonatomic, copy) NSString *commonMistake;
@property (nonatomic, copy) NSString *aiExplain;    // plain-language explanation
@property (nonatomic, copy) NSArray<NSString *> *tags;

@end

NS_ASSUME_NONNULL_END
