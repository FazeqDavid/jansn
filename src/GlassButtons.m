#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static const NSInteger kGlassTag = 98765;

static CGFloat GlassCornerRadiusForButton(UIButton *btn) {
    CGSize sz = btn.bounds.size;
    if (btn.layer.cornerRadius > 0.0) {
        return btn.layer.cornerRadius;
    }
    return MIN(sz.height * 0.5, 12.0);
}

static void ReplaceButtonBackgroundWithGlass(UIButton *btn) {
    if (![btn isKindOfClass:[UIButton class]]) return;

    CGSize sz = btn.bounds.size;
    if (sz.width < 44.0 || sz.height < 24.0) return;

    // Scoate fundalul solid existent al butonului ca să nu rămână peste sau sub blur
    if (![btn.backgroundColor isEqual:[UIColor clearColor]]) {
        btn.backgroundColor = [UIColor clearColor];
    }

    // Curăță eventuale straturi de blur vechi/duplicate și păstrează doar unul curat
    UIVisualEffectView *glassView = nil;
    for (UIView *sub in [btn.subviews copy]) {
        if (sub.tag == kGlassTag && [sub isKindOfClass:[UIVisualEffectView class]]) {
            if (!glassView) {
                glassView = (UIVisualEffectView *)sub;
            } else {
                [sub removeFromSuperview];
            }
        }
    }

    if (!glassView) {
        UIBlurEffectStyle style;
        if (@available(iOS 13.0, *)) {
            style = UIBlurEffectStyleSystemUltraThinMaterialDark;
        } else {
            style = UIBlurEffectStyleDark;
        }
        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:style];
        glassView = [[UIVisualEffectView alloc] initWithEffect:blur];
        glassView.tag = kGlassTag;
        glassView.userInteractionEnabled = NO;
        glassView.alpha = 0.85;
        [btn insertSubview:glassView atIndex:0];
    } else if ([btn.subviews firstObject] != glassView) {
        [btn insertSubview:glassView atIndex:0];
    }

    CGFloat radius = GlassCornerRadiusForButton(btn);
    glassView.frame = btn.bounds;
    glassView.layer.cornerRadius = radius;
    glassView.layer.masksToBounds = YES;
}

@interface UIButton (GlassReplaceHook)
@end

@implementation UIButton (GlassReplaceHook)

+ (void)load {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class cls = [UIButton class];

        SEL origLayout = @selector(layoutSubviews);
        SEL swizLayout = @selector(glassReplace_layoutSubviews);
        Method m1 = class_getInstanceMethod(cls, origLayout);
        Method m2 = class_getInstanceMethod(cls, swizLayout);
        if (m1 && m2) {
            method_exchangeImplementations(m1, m2);
        }

        SEL origMove = @selector(didMoveToWindow);
        SEL swizMove = @selector(glassReplace_didMoveToWindow);
        Method m3 = class_getInstanceMethod(cls, origMove);
        Method m4 = class_getInstanceMethod(cls, swizMove);
        if (m3 && m4) {
            method_exchangeImplementations(m3, m4);
        }
    });
}

- (void)glassReplace_layoutSubviews {
    [self glassReplace_layoutSubviews];
    ReplaceButtonBackgroundWithGlass(self);
}

- (void)glassReplace_didMoveToWindow {
    [self glassReplace_didMoveToWindow];
    if (self.window) {
        ReplaceButtonBackgroundWithGlass(self);
    }
}

@end
