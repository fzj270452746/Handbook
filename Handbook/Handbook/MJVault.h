// MJVault.h — local data store (JSON + UserDefaults, no singleton abuse)

#import <Foundation/Foundation.h>
#import "MJYaku.h"

NS_ASSUME_NONNULL_BEGIN

@interface MJVault : NSObject

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)shared; // one justified singleton: read-only data store

- (NSArray<MJYaku *> *)yakuForRegion:(MJRegion)region;
- (NSArray<MJYaku *> *)allYaku;
- (nullable MJYaku *)yakuByID:(NSInteger)yakuID;
- (NSArray<MJYaku *> *)searchYaku:(NSString *)query region:(MJRegion)region;

// Favorites — stored in UserDefaults
- (void)toggleFavorite:(NSInteger)yakuID;
- (BOOL)isFavorite:(NSInteger)yakuID;
- (NSArray<MJYaku *> *)favorites;

// Daily yaku — changes once per calendar day
- (MJYaku *)dailyYaku;

// Recent views — stored in UserDefaults (max 20)
- (void)recordView:(NSInteger)yakuID;
- (NSArray<MJYaku *> *)recentViews;

// Learning status — 0=unlearned, 1=learning, 2=mastered
- (NSInteger)learningStatusForYaku:(NSInteger)yakuID;
- (void)setLearningStatus:(NSInteger)status forYaku:(NSInteger)yakuID;
- (NSArray<MJYaku *> *)yakuForRegion:(MJRegion)region learningStatus:(NSInteger)status; // -1 = all

// Quiz stats — stored in UserDefaults
- (NSInteger)quizTotal;
- (NSInteger)quizCorrect;
- (void)recordQuizResult:(BOOL)correct;
- (void)resetQuizStats;

@end

NS_ASSUME_NONNULL_END
