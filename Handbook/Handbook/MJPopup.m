// MJPopup.m

#import "MJPopup.h"
#import "MJTheme.h"

@interface MJPopupView : UIView
@property (nonatomic, copy) void (^onDismiss)(void);
@property (nonatomic, copy) void (^onConfirm)(void);
- (void)show;
- (void)dismiss;
@end

@implementation MJPopupView {
    UIView  *_overlay;
    UIView  *_card;
    UILabel *_titleLabel;
    UILabel *_msgLabel;
    UIButton *_closeBtn;
    UIButton *_confirmBtn;
}

- (instancetype)initWithTitle:(NSString *)title message:(NSString *)msg hasConfirm:(BOOL)hasConfirm {
    self = [super initWithFrame:CGRectZero]; // frame set in show
    self.backgroundColor = UIColor.clearColor;

    _overlay = [UIView new];
    _overlay.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.6];
    _overlay.frame = self.bounds;
    _overlay.alpha = 0;
    [self addSubview:_overlay];

    _card = [UIView new];
    _card.backgroundColor = [UIColor whiteColor];
    _card.layer.cornerRadius = 20;
    _card.layer.shadowColor  = [UIColor colorWithRed:0.55 green:0.36 blue:0.96 alpha:1].CGColor;
    _card.layer.shadowOffset = CGSizeMake(0, 8);
    _card.layer.shadowRadius = 20;
    _card.layer.shadowOpacity = 0.25;
    [self addSubview:_card];

    // Purple top bar
    UIView *bar = [UIView new];
    bar.backgroundColor = MJPurple;
    bar.frame = CGRectMake(0, 0, 1, 1); // sized in layout
    bar.layer.cornerRadius = 3;
    bar.tag = 1;
    [_card addSubview:bar];

    _titleLabel = [UILabel new];
    _titleLabel.text = title;
    _titleLabel.font = MJFontBold(18);
    _titleLabel.textColor = MJIvory;
    _titleLabel.numberOfLines = 1;
    [_card addSubview:_titleLabel];

    _msgLabel = [UILabel new];
    _msgLabel.text = msg;
    _msgLabel.font = MJFont(14);
    _msgLabel.textColor = MJIvoryDim;
    _msgLabel.numberOfLines = 0;
    [_card addSubview:_msgLabel];

    _closeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    [_closeBtn setTitle:hasConfirm ? @"Cancel" : @"Got it" forState:UIControlStateNormal];
    _closeBtn.titleLabel.font = MJFontMedium(15);
    [_closeBtn setTitleColor:MJIvoryDim forState:UIControlStateNormal];
    _closeBtn.backgroundColor = [MJPurple colorWithAlphaComponent:0.08];
    _closeBtn.layer.cornerRadius = 10;
    [_closeBtn addTarget:self action:@selector(dismiss) forControlEvents:UIControlEventTouchUpInside];
    [_card addSubview:_closeBtn];

    if (hasConfirm) {
        _confirmBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        [_confirmBtn setTitle:@"Confirm" forState:UIControlStateNormal];
        _confirmBtn.titleLabel.font = MJFontBold(15);
        [_confirmBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        _confirmBtn.backgroundColor = MJPurple;
        _confirmBtn.layer.cornerRadius = 10;
        [_confirmBtn addTarget:self action:@selector(confirm) forControlEvents:UIControlEventTouchUpInside];
        [_card addSubview:_confirmBtn];
    }

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismiss)];
    [_overlay addGestureRecognizer:tap];

    [self layoutCard];
    return self;
}

- (void)layoutCard {
    CGFloat sw  = self.bounds.size.width;
    CGFloat sh  = self.bounds.size.height;
    CGFloat cw  = MIN(sw - 48, 340);
    CGFloat pad = 20;

    CGSize msgSize = [_msgLabel sizeThatFits:CGSizeMake(cw - pad*2, CGFLOAT_MAX)];
    CGFloat btnH = 44;
    CGFloat ch   = pad + 28 + 12 + msgSize.height + 20 + btnH + pad;

    _card.frame = CGRectMake((sw - cw)/2, (sh - ch)/2, cw, ch);

    UIView *bar = [_card viewWithTag:1];
    bar.frame = CGRectMake(pad, pad, 4, 24);

    _titleLabel.frame = CGRectMake(pad + 12, pad, cw - pad*2 - 12, 26);
    _msgLabel.frame   = CGRectMake(pad, pad + 36, cw - pad*2, msgSize.height);

    CGFloat btnY = ch - pad - btnH;
    if (_confirmBtn) {
        CGFloat half = (cw - pad*2 - 8) / 2;
        _closeBtn.frame   = CGRectMake(pad, btnY, half, btnH);
        _confirmBtn.frame = CGRectMake(pad + half + 8, btnY, half, btnH);
    } else {
        _closeBtn.frame = CGRectMake(pad, btnY, cw - pad*2, btnH);
    }
}

- (void)show {
    UIWindow *win = UIApplication.sharedApplication.windows.firstObject;
    self.frame = win.bounds;
    _overlay.frame = self.bounds;
    [self layoutCard];
    [win addSubview:self];
    _card.transform = CGAffineTransformMakeScale(0.85, 0.85);
    _card.alpha = 0;
    [UIView animateWithDuration:0.28 delay:0 usingSpringWithDamping:0.72 initialSpringVelocity:0.5 options:0 animations:^{
        self->_overlay.alpha = 1;
        self->_card.alpha = 1;
        self->_card.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)dismiss {
    [UIView animateWithDuration:0.2 animations:^{
        self->_overlay.alpha = 0;
        self->_card.alpha = 0;
        self->_card.transform = CGAffineTransformMakeScale(0.9, 0.9);
    } completion:^(BOOL done) {
        [self removeFromSuperview];
        if (self->_onDismiss) self->_onDismiss();
    }];
}

- (void)confirm {
    [UIView animateWithDuration:0.2 animations:^{
        self->_overlay.alpha = 0;
        self->_card.alpha = 0;
        self->_card.transform = CGAffineTransformMakeScale(0.9, 0.9);
    } completion:^(BOOL done) {
        [self removeFromSuperview];
        if (self->_onConfirm) self->_onConfirm();
    }];
}

@end

// ─────────────────────────────────────────────────────────────────────────────

@implementation MJPopup

+ (void)showTitle:(NSString *)title message:(NSString *)message in:(UIViewController *)vc {
    [self showTitle:title message:message in:vc confirm:nil];
}

+ (void)showTitle:(NSString *)title message:(NSString *)message in:(UIViewController *)vc confirm:(void(^)(void))confirm {
    MJPopupView *popup = [[MJPopupView alloc] initWithTitle:title message:message hasConfirm:confirm != nil];
    popup.onConfirm = confirm;
    [popup show];
}

@end
