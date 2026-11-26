#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#include "CoinSettings.hpp"

static NSString *const PreferencesKey = @"AUTOCAT.TsumPreview.Settings.v1";
static UIColor *AccentColor() { return [UIColor colorWithRed:.78 green:.72 blue:1 alpha:1]; }
static UIColor *TextColor() { return [UIColor colorWithRed:.98 green:.96 blue:1 alpha:1]; }
static const CGFloat PanelWidth = 340, Margin = 8, LauncherSide = 48, PanelHeight = 370;

@interface MenuSurface : UIView
@property(nonatomic,strong) UIButton *launcher;
@property(nonatomic,strong) UIView *panel;
@property(nonatomic) CGPoint anchor;
@property(nonatomic) BOOL positioned;
@end
@implementation MenuSurface
- (UIView *)hitTest:(CGPoint)p withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:p withEvent:event];
    if (hit && (hit == self.launcher || hit == self.panel || [hit isDescendantOfView:self.launcher] || [hit isDescendantOfView:self.panel])) return hit;
    return nil;
}
- (void)safeAreaInsetsDidChange { [super safeAreaInsetsDidChange]; [self setNeedsLayout]; }
- (void)layoutSubviews {
    [super layoutSubviews];
    if (!self.launcher || !self.panel) return;
    CGRect safe = CGRectInset(UIEdgeInsetsInsetRect(self.bounds,self.safeAreaInsets),Margin,Margin);
    if (CGRectIsEmpty(safe)) return;
    UIView *v = self.panel.hidden ? self.launcher : self.panel;
    CGFloat scale = v == self.panel ? MIN(.90, MIN(CGRectGetWidth(safe)/PanelWidth,CGRectGetHeight(safe)/PanelHeight)) : 1;
    v.transform = CGAffineTransformMakeScale(scale,scale);
    CGSize size = CGSizeMake(v.bounds.size.width*scale,v.bounds.size.height*scale);
    if (!self.positioned) { self.anchor = CGPointMake(CGRectGetMaxX(safe),CGRectGetMidY(safe)); self.positioned = YES; }
    CGPoint p = self.anchor;
    p.x = MIN(CGRectGetMaxX(safe),MAX(CGRectGetMinX(safe)+size.width,p.x));
    p.y = MIN(CGRectGetMaxY(safe)-size.height,MAX(CGRectGetMinY(safe),p.y));
    self.anchor = p;
    v.center = CGPointMake(p.x-size.width/2,p.y+size.height/2);
}
@end

@interface DemoController : UIViewController <UITextFieldDelegate>
@end
@implementation DemoController {
    tsum::Settings _settings;
    MenuSurface *_surface;
    UITextField *_coinField;
    UISwitch *_coinSwitch, *_keepSwitch, *_privacySwitch;
    UILabel *_result, *_status;
    UIView *_privacyCover;
    BOOL _inactive;
}
- (UILabel *)label:(NSString *)text frame:(CGRect)frame size:(CGFloat)size {
    UILabel *l = [[UILabel alloc] initWithFrame:frame]; l.text = text; l.font = [UIFont boldSystemFontOfSize:size]; l.textColor = TextColor(); return l;
}
- (UIButton *)button:(NSString *)title frame:(CGRect)frame action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem]; b.frame = frame; [b setTitle:title forState:UIControlStateNormal]; [b setTitleColor:TextColor() forState:UIControlStateNormal]; b.titleLabel.font = [UIFont boldSystemFontOfSize:15]; b.layer.cornerRadius = 8; b.layer.borderWidth = 1; b.layer.borderColor = [AccentColor() colorWithAlphaComponent:.54].CGColor; b.backgroundColor = [UIColor colorWithRed:.14 green:.10 blue:.24 alpha:.64]; if (action) [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside]; return b;
}
- (void)loadSettings {
    NSDictionary *d = [NSUserDefaults.standardUserDefaults dictionaryForKey:PreferencesKey];
    if (![d[@"keep"] isKindOfClass:NSNumber.class] || ![d[@"keep"] boolValue]) return;
    _settings.enabled = [d[@"enabled"] isKindOfClass:NSNumber.class] && [d[@"enabled"] boolValue]; _settings.privacy = [d[@"privacy"] isKindOfClass:NSNumber.class] && [d[@"privacy"] boolValue];
    NSNumber *n = d[@"amount"];
    if ([n isKindOfClass:NSNumber.class] && n.longLongValue >= 0 && n.longLongValue <= tsum::Settings::limit) _settings.amount = n.unsignedIntValue;
}
- (void)saveSettings {
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    if (!_settings.keep) { [d removeObjectForKey:PreferencesKey]; return; }
    [d setObject:@{@"keep":@YES,@"enabled":@(_settings.enabled),@"privacy":@(_settings.privacy),@"amount":@(_settings.amount)} forKey:PreferencesKey];
}
- (UISwitch *)addSwitch:(NSString *)name y:(CGFloat)y value:(BOOL)value panel:(UIView *)panel action:(SEL)action {
    [panel addSubview:[self label:name frame:CGRectMake(16,y,235,36) size:15]];
    UISwitch *s = [[UISwitch alloc] initWithFrame:CGRectZero]; s.onTintColor = AccentColor(); s.center = CGPointMake(298,y+18); s.on = value; s.accessibilityLabel = name; [s addTarget:self action:action forControlEvents:UIControlEventValueChanged]; [panel addSubview:s]; return s;
}
- (void)viewDidLoad {
    [super viewDidLoad]; [self loadSettings];
    self.view.backgroundColor = [UIColor colorWithRed:.08 green:.07 blue:.13 alpha:1];
    UIStackView *body = [[UIStackView alloc] init]; body.axis = UILayoutConstraintAxisVertical; body.alignment = UIStackViewAlignmentCenter; body.spacing = 18; body.translatesAutoresizingMaskIntoConstraints = NO; [self.view addSubview:body];
    UILabel *heading = [self label:@"TSUM / LOCAL TEST" frame:CGRectZero size:22]; [body addArrangedSubview:heading];
    _result = [self label:@"" frame:CGRectZero size:26]; [body addArrangedSubview:_result];
    UIButton *test = [self button:@"リザルトをテスト" frame:CGRectZero action:@selector(runTest)]; [body addArrangedSubview:test]; [test.widthAnchor constraintEqualToConstant:230].active = YES; [test.heightAnchor constraintEqualToConstant:44].active = YES;
    [NSLayoutConstraint activateConstraints:@[[body.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],[body.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor]]];
    _surface = [[MenuSurface alloc] initWithFrame:self.view.bounds]; _surface.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; [self.view addSubview:_surface];
    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(0,0,PanelWidth,PanelHeight)]; panel.layer.cornerRadius = 16; panel.layer.borderColor = [AccentColor() colorWithAlphaComponent:.54].CGColor; panel.layer.borderWidth = 1; panel.clipsToBounds = YES; panel.hidden = YES;
    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]]; blur.frame = panel.bounds; blur.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; blur.userInteractionEnabled = NO; [panel addSubview:blur];
    UIView *shade = [[UIView alloc] initWithFrame:blur.contentView.bounds]; shade.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; shade.backgroundColor = [UIColor colorWithRed:.09 green:.06 blue:.16 alpha:.56]; [blur.contentView addSubview:shade];
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0,0,PanelWidth,48)]; header.backgroundColor = [UIColor colorWithRed:.14 green:.10 blue:.24 alpha:.64]; [panel addSubview:header];
    UILabel *title = [self label:@"AUTOCAT JP" frame:CGRectMake(48,0,244,48) size:17]; title.textAlignment = NSTextAlignmentCenter; [header addSubview:title];
    UIButton *close = [self button:@"−" frame:CGRectMake(294,8,30,32) action:@selector(toggleMenu)]; [header addSubview:close]; close.accessibilityLabel = @"閉じる";
    _coinSwitch = [self addSwitch:@"コイン指定（ローカル）" y:58 value:_settings.enabled panel:panel action:@selector(changeCoin)];
    [panel addSubview:[self label:@"指定コイン数" frame:CGRectMake(16,103,148,36) size:15]];
    _coinField = [[UITextField alloc] initWithFrame:CGRectMake(166,103,158,36)]; _coinField.text = [NSString stringWithFormat:@"%u",_settings.amount]; _coinField.textColor = TextColor(); _coinField.textAlignment = NSTextAlignmentCenter; _coinField.font = [UIFont monospacedDigitSystemFontOfSize:16 weight:UIFontWeightMedium]; _coinField.keyboardType = UIKeyboardTypeNumberPad; _coinField.layer.cornerRadius = 8; _coinField.layer.borderWidth = 1; _coinField.layer.borderColor = AccentColor().CGColor; _coinField.delegate = self; _coinField.accessibilityLabel = @"指定コイン数"; [panel addSubview:_coinField];
    _status = [self label:@"0〜100,000,000" frame:CGRectMake(16,145,308,20) size:12]; _status.textColor = AccentColor(); [panel addSubview:_status];
    _keepSwitch = [self addSwitch:@"機能保持" y:173 value:_settings.keep panel:panel action:@selector(changeKeep)];
    _privacySwitch = [self addSwitch:@"画面収録時の保護" y:218 value:_settings.privacy panel:panel action:@selector(changePrivacy)];
    UIButton *logout = [self button:@"ログアウト（未実装）" frame:CGRectMake(16,266,308,42) action:NULL]; logout.enabled = NO; logout.alpha = .45; [panel addSubview:logout];
    [panel addSubview:[self button:@"適用 / 閉じる" frame:CGRectMake(16,316,308,40) action:@selector(applyAndClose)]];
    _surface.panel = panel; [_surface addSubview:panel];
    UIButton *launcher = [self button:@"AC" frame:CGRectMake(0,0,LauncherSide,LauncherSide) action:@selector(toggleMenu)]; launcher.layer.cornerRadius = LauncherSide/2; launcher.accessibilityLabel = @"AUTOCAT JP メニュー"; _surface.launcher = launcher; [_surface addSubview:launcher];
    for (UIView *dragView in @[launcher,header]) { UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)]; [dragView addGestureRecognizer:pan]; }
    UIToolbar *bar = [[UIToolbar alloc] initWithFrame:CGRectMake(0,0,320,44)]; bar.items = @[[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(commitInput)]]; _coinField.inputAccessoryView = bar;
    _privacyCover = [[UIView alloc] initWithFrame:self.view.bounds]; _privacyCover.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; _privacyCover.backgroundColor = UIColor.blackColor; _privacyCover.hidden = YES; _privacyCover.userInteractionEnabled = NO; [self.view addSubview:_privacyCover];
    NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
    [nc addObserver:self selector:@selector(captureChanged:) name:UIScreenCapturedDidChangeNotification object:nil];
    [nc addObserver:self selector:@selector(inactive:) name:UIApplicationWillResignActiveNotification object:nil];
    [nc addObserver:self selector:@selector(active:) name:UIApplicationDidBecomeActiveNotification object:nil];
    _inactive = UIApplication.sharedApplication.applicationState != UIApplicationStateActive;
    [self refreshPrivacy]; [self runTest];
}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (void)drag:(UIPanGestureRecognizer *)g { CGPoint delta = [g translationInView:_surface]; _surface.anchor = CGPointMake(_surface.anchor.x+delta.x,_surface.anchor.y+delta.y); [g setTranslation:CGPointZero inView:_surface]; [_surface setNeedsLayout]; }
- (void)toggleMenu { if (!_surface.panel.hidden) [self commitInput]; _surface.panel.hidden = !_surface.panel.hidden; _surface.launcher.hidden = !_surface.panel.hidden; [_surface setNeedsLayout]; }
- (BOOL)validateInput {
    const char *p = _coinField.text.UTF8String; std::uint32_t value = 0;
    if (!p || !tsum::parseCoin(p,value)) { _status.text = @"整数を0〜100,000,000で入力してください"; _status.textColor = UIColor.systemRedColor; return NO; }
    _settings.amount = value; _status.text = @"0〜100,000,000"; _status.textColor = AccentColor(); [self saveSettings]; [self runTest]; return YES;
}
- (void)commitInput { [self validateInput]; [_coinField resignFirstResponder]; }
- (void)applyAndClose { if ([self validateInput]) [self toggleMenu]; }
- (void)textFieldDidEndEditing:(UITextField *)textField { [self validateInput]; }
- (void)changeCoin { _settings.enabled = _coinSwitch.on; [self saveSettings]; [self runTest]; }
- (void)changeKeep { _settings.keep = _keepSwitch.on; [self saveSettings]; }
- (void)changePrivacy { _settings.privacy = _privacySwitch.on; [self saveSettings]; [self refreshPrivacy]; }
- (void)runTest { _result.text = [NSString stringWithFormat:@"%u コイン",tsum::localResult(_settings,100)]; }
- (void)refreshPrivacy { _privacyCover.hidden = !(_settings.privacy && (_inactive || UIScreen.mainScreen.isCaptured)); }
- (void)captureChanged:(NSNotification *)notification { [self refreshPrivacy]; }
- (void)inactive:(NSNotification *)notification { _inactive = YES; [self refreshPrivacy]; }
- (void)active:(NSNotification *)notification { _inactive = NO; [self refreshPrivacy]; }
@end

@interface DemoAppDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation DemoAppDelegate
- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds]; self.window.rootViewController = [DemoController new]; [self.window makeKeyAndVisible]; return YES;
}
@end
int main(int argc,char **argv) { @autoreleasepool { return UIApplicationMain(argc,argv,nil,NSStringFromClass(DemoAppDelegate.class)); } }
