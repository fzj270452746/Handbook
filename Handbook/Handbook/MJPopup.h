// MJPopup.h — custom dialog, no system alerts

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface MJPopup : NSObject

+ (void)showTitle:(NSString *)title message:(NSString *)message in:(UIViewController *)vc;
+ (void)showTitle:(NSString *)title message:(NSString *)message in:(UIViewController *)vc confirm:(nullable void(^)(void))confirm;

@end

NS_ASSUME_NONNULL_END
