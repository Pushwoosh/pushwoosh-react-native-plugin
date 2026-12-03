//
//  PWPluginInlineSlotManager.m
//  Pushwoosh React Native Plugin
//  (c) Pushwoosh 2026
//

#import <React/RCTViewManager.h>
#import <React/RCTComponent.h>

/// The members of the SDK's PushwooshInlineView the slot uses. Declared so that ARC sees the init family:
/// the class itself is looked up at run time.
@protocol PWPluginSDKInlineView <NSObject>
- (instancetype)initWithSlotId:(NSString *)slotId;
@property (nonatomic, copy) NSString *slotId;
@property (nonatomic, copy) void (^onHeightChange)(CGFloat height);
@end

/// The view behind the JS PushwooshInlineSlot: holds the SDK's PushwooshInlineView and reports the
/// height its banner needs, which the JS component animates to. The SDK view is taken at run time,
/// since the PushwooshInApp module is optional (the Swift package with in_app: true) and the trunk
/// pods 7.2.8 have no inline banners: without it the slot stays empty and zero high.
@interface PWPluginInlineSlotView : UIView
@property (nonatomic, copy) NSString *slotId;
@property (nonatomic, copy) RCTDirectEventBlock onHeightChange;
@end

@implementation PWPluginInlineSlotView {
    UIView<PWPluginSDKInlineView> *_slotView;
}

- (void)setSlotId:(NSString *)slotId {
    _slotId = [slotId copy];
    if (_slotView) {
        _slotView.slotId = _slotId ?: @"";
        return;
    }
    Class slotViewClass = NSClassFromString(@"PushwooshInlineView");
    if (![slotViewClass instancesRespondToSelector:@selector(initWithSlotId:)]) {
        return;
    }
    _slotView = [(UIView<PWPluginSDKInlineView> *)[slotViewClass alloc] initWithSlotId:_slotId ?: @""];
    _slotView.frame = self.bounds;
    __weak PWPluginInlineSlotView *weakSelf = self;
    _slotView.onHeightChange = ^(CGFloat height) {
        PWPluginInlineSlotView *strongSelf = weakSelf;
        if (strongSelf.onHeightChange) {
            strongSelf.onHeightChange(@{ @"height" : @(height) });
        }
    };
    [self addSubview:_slotView];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    if (_slotView && !CGRectEqualToRect(_slotView.frame, self.bounds)) {
        _slotView.frame = self.bounds;
    }
}

@end

// Not named after an SDK class: React Native resolves components and modules by class name too.
@interface PWPluginInlineSlotManager : RCTViewManager
@end

@implementation PWPluginInlineSlotManager

RCT_EXPORT_MODULE(PushwooshInlineSlotView)

RCT_EXPORT_VIEW_PROPERTY(slotId, NSString)
RCT_EXPORT_VIEW_PROPERTY(onHeightChange, RCTDirectEventBlock)

- (UIView *)view {
    return [PWPluginInlineSlotView new];
}

@end
