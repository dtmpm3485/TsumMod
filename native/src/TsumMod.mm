#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#include <mach-o/dyld.h>
#include <mach-o/loader.h>
#include <mach/machine.h>
#include <cstdint>
#include <cstring>
#include "CoinState.hpp"

namespace {
constexpr uintptr_t Site=0x1c8680, Code=0x22c0100, Config=0x2b22070;
constexpr uint32_t Branch=0x1483dea0;
constexpr uint32_t Trampoline[]={0xf81f0ff0,0xd0004310,0x9101c210,0x88dffe10,0x36f80090,0x12007a01,0xf84107f0,0x177c215a,0x0b090101,0xf84107f0,0x177c2157};
constexpr uintptr_t MedalSite=0x498ce8, MedalCode=0x22c0140;
constexpr uint32_t MedalBranch=0x14789d16;
constexpr uint32_t MedalTrampoline[]={0xf81f0ff0,0xd0004310,0x9101d210,0x88dffe10,0x36f80090,0x12007a01,0xf84107f0,0x178762e4,0xaa0003e1,0xf84107f0,0x178762e1};
NSString *const Pref=@"autocat.tsum.native.v1";
constexpr CGFloat W=340,H=405,Side=48;
UIColor *Accent(){return [UIColor colorWithRed:.78 green:.72 blue:1 alpha:1];}
UIColor *Ink(){return [UIColor colorWithRed:.98 green:.96 blue:1 alpha:1];}
uint32_t *ConfigPointer(){
    NSBundle *bundle=NSBundle.mainBundle;
    if(![bundle.bundleIdentifier isEqualToString:@"com.linecorp.LGTMTM"] || ![[bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] isEqualToString:@"12.11.0"]) return nullptr;
    const auto *h=reinterpret_cast<const mach_header_64 *>(_dyld_get_image_header(0));
    if(!h||h->magic!=MH_MAGIC_64||h->cputype!=CPU_TYPE_ARM64||h->sizeofcmds>0x4000-sizeof(*h)) return nullptr;
    const auto *p=reinterpret_cast<const uint8_t *>(h)+sizeof(*h), *end=p+h->sizeofcmds;
    bool valid=false; uint64_t textBase=0;
    for(uint32_t i=0;i<h->ncmds;i++){
        if(static_cast<size_t>(end-p)<sizeof(load_command))return nullptr;
        const auto *lc=reinterpret_cast<const load_command *>(p);
        if(lc->cmdsize<sizeof(*lc)||lc->cmdsize>static_cast<size_t>(end-p))return nullptr;
        if(lc->cmd==LC_SEGMENT_64&&lc->cmdsize>=sizeof(segment_command_64)){
            const auto *s=reinterpret_cast<const segment_command_64 *>(p);
            if(s->nsects>(lc->cmdsize-sizeof(*s))/sizeof(section_64))return nullptr;
            if(std::strncmp(s->segname,"__TEXT",16)==0&&s->fileoff==0&&s->vmsize>=MedalCode+sizeof(MedalTrampoline))textBase=s->vmaddr;
            if(std::strncmp(s->segname,"__DATA",16)==0&&(s->initprot&2)&&textBase){
                auto *sec=reinterpret_cast<const section_64 *>(s+1);
                for(uint32_t j=0;j<s->nsects;j++)if(std::strncmp(sec[j].sectname,"__tsumcfg",16)==0&&sec[j].addr==textBase+Config&&sec[j].size==8&&(sec[j].flags&SECTION_TYPE)==S_ZEROFILL&&s->vmsize>=8&&sec[j].addr>=s->vmaddr&&sec[j].addr-s->vmaddr<=s->vmsize-8)valid=true;
            }
        }
        p+=lc->cmdsize;
    }
    if(p!=end||!valid||!textBase)return nullptr;
    auto base=reinterpret_cast<uintptr_t>(h);
    if(*reinterpret_cast<const uint32_t *>(base+Site)!=Branch||std::memcmp(reinterpret_cast<const void *>(base+Code),Trampoline,sizeof(Trampoline))||*reinterpret_cast<const uint32_t *>(base+MedalSite)!=MedalBranch||std::memcmp(reinterpret_cast<const void *>(base+MedalCode),MedalTrampoline,sizeof(MedalTrampoline)))return nullptr;
    return reinterpret_cast<uint32_t *>(base+Config);
}
void Publish(uint32_t *ptr,bool enabled,uint32_t amount,uint32_t max){if(ptr)__atomic_store_n(ptr,tsum::pack(enabled,amount,max),__ATOMIC_RELEASE); }
}

@interface TsumSurface : UIView
@property(nonatomic,strong) UIView *panel;
@property(nonatomic,strong) UIButton *launcher;
@property(nonatomic) CGPoint anchor;
@property(nonatomic) BOOL placed;
@end
@implementation TsumSurface
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit=[super hitTest:point withEvent:event];
    return hit==self?nil:hit;
}
- (void)safeAreaInsetsDidChange{[super safeAreaInsetsDidChange];[self setNeedsLayout];}
- (void)layoutSubviews{
    [super layoutSubviews];
    if(!self.panel||!self.launcher)return;
    CGRect safe=CGRectInset(UIEdgeInsetsInsetRect(self.bounds,self.safeAreaInsets),8,8);
    if(CGRectIsEmpty(safe))return;
    UIView *v=self.panel.hidden?self.launcher:self.panel;
    CGFloat scale=v==self.panel?MIN(.90,MIN(safe.size.width/W,safe.size.height/H)):MIN(1.,MIN(safe.size.width/Side,safe.size.height/Side));
    v.transform=CGAffineTransformMakeScale(scale,scale);
    CGSize z=CGSizeMake(v.bounds.size.width*scale,v.bounds.size.height*scale);
    if(!self.placed){self.anchor=CGPointMake(CGRectGetMaxX(safe),CGRectGetMidY(safe));self.placed=YES;}
    CGPoint a=self.anchor;
    a.x=MIN(CGRectGetMaxX(safe),MAX(CGRectGetMinX(safe)+z.width,a.x));
    a.y=MIN(CGRectGetMaxY(safe)-z.height,MAX(CGRectGetMinY(safe),a.y));
    self.anchor=a;v.center=CGPointMake(a.x-z.width/2,a.y+z.height/2);
}
@end

@interface TsumController:NSObject<UITextFieldDelegate>
- (void)start;
@end
@implementation TsumController{
    TsumSurface *_surface;
    UITextField *_field,*_medalField;
    UISwitch *_coin,*_medal,*_keepSwitch,*_privacySwitch;
    UILabel *_status,*_medalStatus;
    __weak UIWindow *_window;
    UIView *_cover;
    uint32_t *_config;
    uint32_t _amount,_medalAmount;
    BOOL _enabled,_medalEnabled,_keep,_privacy,_inactive;
}
- (UILabel *)label:(NSString *)name frame:(CGRect)frame size:(CGFloat)size{
    UILabel *v=[[UILabel alloc]initWithFrame:frame];v.text=name;v.textColor=Ink();v.font=[UIFont boldSystemFontOfSize:size];return v;
}
- (UIButton *)button:(NSString *)name frame:(CGRect)frame action:(SEL)action{
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.frame=frame;[b setTitle:name forState:UIControlStateNormal];[b setTitleColor:Ink() forState:UIControlStateNormal];b.titleLabel.font=[UIFont boldSystemFontOfSize:15];b.layer.cornerRadius=8;b.layer.borderWidth=1;b.layer.borderColor=[Accent() colorWithAlphaComponent:.54].CGColor;b.backgroundColor=[UIColor colorWithRed:.14 green:.10 blue:.24 alpha:.64];if(action)[b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];return b;
}
- (UISwitch *)switchRow:(NSString *)name y:(CGFloat)y action:(SEL)action value:(BOOL)value{
    UIView *p=_surface.panel;[p addSubview:[self label:name frame:CGRectMake(16,y,235,34) size:15]];
    UISwitch *s=[[UISwitch alloc]initWithFrame:CGRectZero];s.center=CGPointMake(298,y+17);s.onTintColor=Accent();s.on=value;s.accessibilityLabel=name;[s addTarget:self action:action forControlEvents:UIControlEventValueChanged];[p addSubview:s];return s;
}
- (void)save{
    NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    if(!_keep){[d removeObjectForKey:Pref];return;}
    [d setObject:@{@"keep":@YES,@"enabled":@(_enabled),@"amount":@(_amount),@"medalEnabled":@(_medalEnabled),@"medalAmount":@(_medalAmount),@"privacy":@(_privacy)} forKey:Pref];
}
- (void)load{
    _keep=YES;_amount=5;_medalAmount=5;
    NSDictionary *d=[NSUserDefaults.standardUserDefaults dictionaryForKey:Pref];
    if(![d[@"keep"] isKindOfClass:NSNumber.class]||![d[@"keep"] boolValue])return;
    NSNumber *amount=d[@"amount"];
    if([amount isKindOfClass:NSNumber.class]&&amount.longLongValue>=0&&amount.longLongValue<=tsum::kCoinMax)_amount=amount.unsignedIntValue;
    _enabled=[d[@"enabled"] isKindOfClass:NSNumber.class]&&[d[@"enabled"] boolValue];
    NSNumber *medal=d[@"medalAmount"];
    if([medal isKindOfClass:NSNumber.class]&&medal.longLongValue>=0&&medal.longLongValue<=tsum::kMedalMax)_medalAmount=medal.unsignedIntValue;
    _medalEnabled=[d[@"medalEnabled"] isKindOfClass:NSNumber.class]&&[d[@"medalEnabled"] boolValue];
    _privacy=[d[@"privacy"] isKindOfClass:NSNumber.class]&&[d[@"privacy"] boolValue];
}
- (UIWindow *)activeWindow{
    UIWindow *fallback=nil;
    for(UIScene *scene in UIApplication.sharedApplication.connectedScenes){
        if(![scene isKindOfClass:UIWindowScene.class]||scene.activationState!=UISceneActivationStateForegroundActive)continue;
        for(UIWindow *w in ((UIWindowScene *)scene).windows){
            if(w.hidden||w.alpha<=0||w.windowLevel!=UIWindowLevelNormal||!w.rootViewController)continue;
            if(w.isKeyWindow)return w;
            if(!fallback)fallback=w;
        }
    }
    if(fallback)return fallback;
    // Legacy applications may not use UIScene at all.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    for(UIWindow *w in UIApplication.sharedApplication.windows){
        if(w.hidden||w.alpha<=0||w.windowLevel!=UIWindowLevelNormal||!w.rootViewController)continue;
        if(w.isKeyWindow)return w;
        if(!fallback)fallback=w;
    }
#pragma clang diagnostic pop
    return fallback;
}
- (UITextField *)amountField:(uint32_t)value y:(CGFloat)y {
    UITextField *f=[[UITextField alloc]initWithFrame:CGRectMake(151,y,173,34)];f.text=[NSString stringWithFormat:@"%u",value];f.textColor=Ink();f.keyboardType=UIKeyboardTypeNumberPad;f.textAlignment=NSTextAlignmentCenter;f.font=[UIFont monospacedDigitSystemFontOfSize:16 weight:UIFontWeightMedium];f.layer.cornerRadius=8;f.layer.borderWidth=1;f.layer.borderColor=Accent().CGColor;f.delegate=self;f.enabled=_config!=nullptr;[_surface.panel addSubview:f];
    UIToolbar *bar=[[UIToolbar alloc]initWithFrame:CGRectMake(0,0,320,44)];bar.items=@[[[UIBarButtonItem alloc]initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],[[UIBarButtonItem alloc]initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(done)]];f.inputAccessoryView=bar;return f;
}
- (void)addPresets:(NSArray<NSString *> *)names values:(NSArray<NSNumber *> *)values y:(CGFloat)y action:(SEL)action{
    CGFloat gap=4,width=(308-gap*(names.count-1))/names.count;
    for(NSUInteger i=0;i<names.count;i++){
        UIButton *b=[self button:names[i] frame:CGRectMake(16+i*(width+gap),y,width,30) action:action];
        b.titleLabel.font=[UIFont boldSystemFontOfSize:12];b.tag=values[i].integerValue;b.enabled=_config!=nullptr;[_surface.panel addSubview:b];
    }
}
- (void)buildUI{
    _surface=[[TsumSurface alloc]initWithFrame:CGRectZero];_surface.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    UIView *p=[[UIView alloc]initWithFrame:CGRectMake(0,0,W,H)];p.hidden=YES;p.layer.cornerRadius=16;p.clipsToBounds=YES;p.layer.borderColor=[Accent() colorWithAlphaComponent:.54].CGColor;p.layer.borderWidth=1;
    _surface.panel=p;[_surface addSubview:p];
    UIVisualEffectView *blur=[[UIVisualEffectView alloc]initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];blur.frame=p.bounds;blur.userInteractionEnabled=NO;[p addSubview:blur];
    UIView *shade=[[UIView alloc]initWithFrame:p.bounds];shade.backgroundColor=[UIColor colorWithRed:.09 green:.06 blue:.16 alpha:.6];shade.userInteractionEnabled=NO;[p addSubview:shade];
    UIView *header=[[UIView alloc]initWithFrame:CGRectMake(0,0,W,44)];header.backgroundColor=[UIColor colorWithRed:.14 green:.10 blue:.24 alpha:.64];[p addSubview:header];
    UILabel *title=[self label:@"AUTOCAT JP" frame:CGRectMake(0,0,W,44) size:17];title.textAlignment=NSTextAlignmentCenter;[header addSubview:title];
    _coin=[self switchRow:@"コイン指定" y:46 action:@selector(coinChanged) value:_enabled];
    [p addSubview:[self label:@"コイン数" frame:CGRectMake(16,80,130,34) size:15]];
    _field=[self amountField:_amount y:80];
    [self addPresets:@[@"100万",@"1000万",@"5000万",@"1億",@"2億"] values:@[@1000000,@10000000,@50000000,@100000000,@200000000] y:119 action:@selector(coinPreset:)];
    _status=[self label:@"" frame:CGRectMake(16,151,308,16) size:11];[p addSubview:_status];
    _medal=[self switchRow:@"メダル指定" y:168 action:@selector(medalChanged) value:_medalEnabled];
    [p addSubview:[self label:@"メダル数" frame:CGRectMake(16,202,130,34) size:15]];
    _medalField=[self amountField:_medalAmount y:202];
    [self addPresets:@[@"10万",@"50万",@"100万"] values:@[@100000,@500000,@1000000] y:241 action:@selector(medalPreset:)];
    _medalStatus=[self label:@"" frame:CGRectMake(16,273,308,16) size:11];[p addSubview:_medalStatus];
    _keepSwitch=[self switchRow:@"機能保持" y:290 action:@selector(keepChanged) value:_keep];
    _privacySwitch=[self switchRow:@"画面収録時の保護" y:324 action:@selector(privacyChanged) value:_privacy];
    UIButton *logout=[self button:@"ログアウト" frame:CGRectMake(16,361,150,36) action:NULL];logout.enabled=NO;logout.alpha=.45;[p addSubview:logout];
    [p addSubview:[self button:@"閉じる" frame:CGRectMake(174,361,150,36) action:@selector(closeMenu)]];
    UIButton *launcher=[self button:@"AC" frame:CGRectMake(0,0,Side,Side) action:@selector(openMenu)];launcher.layer.cornerRadius=Side/2;_surface.launcher=launcher;[_surface addSubview:launcher];
    for(UIView *v in @[header,launcher]){UIPanGestureRecognizer *g=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(drag:)];[v addGestureRecognizer:g];}
    _coin.enabled=_medal.enabled=_config!=nullptr;
    if(!_config){_status.text=@"対象バイナリ不一致";_status.textColor=UIColor.systemRedColor;}
    _cover=[[UIView alloc]initWithFrame:CGRectZero];_cover.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;_cover.backgroundColor=UIColor.blackColor;_cover.hidden=YES;_cover.userInteractionEnabled=NO;
}
- (void)attach{
    UIWindow *w=[self activeWindow];if(!w)return;
    if(!_surface)[self buildUI];
    if(_window!=w||_surface.superview!=w){[_surface removeFromSuperview];[_cover removeFromSuperview];_window=w;_surface.frame=w.bounds;_cover.frame=w.bounds;[w addSubview:_surface];[w addSubview:_cover];}
    [w bringSubviewToFront:_surface];[w bringSubviewToFront:_cover];[self refreshPrivacy];
}
- (void)start{
    _config=ConfigPointer();[self load];if(!_config){_enabled=NO;_medalEnabled=NO;}[self publish];
    NSNotificationCenter *n=NSNotificationCenter.defaultCenter;
    [n addObserver:self selector:@selector(active:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [n addObserver:self selector:@selector(inactive:) name:UIApplicationWillResignActiveNotification object:nil];
    [n addObserver:self selector:@selector(windowChanged:) name:UIWindowDidBecomeKeyNotification object:nil];
    [n addObserver:self selector:@selector(capture:) name:UIScreenCapturedDidChangeNotification object:nil];
    _inactive=UIApplication.sharedApplication.applicationState!=UIApplicationStateActive;[self attach];
}
- (void)dealloc{[NSNotificationCenter.defaultCenter removeObserver:self];}
- (void)drag:(UIPanGestureRecognizer *)g{CGPoint d=[g translationInView:_surface];_surface.anchor=CGPointMake(_surface.anchor.x+d.x,_surface.anchor.y+d.y);[g setTranslation:CGPointZero inView:_surface];[_surface setNeedsLayout];}
- (void)openMenu{_surface.panel.hidden=NO;_surface.launcher.hidden=YES;[_surface setNeedsLayout];}
- (void)publish{
    if(_config){Publish(_config,_enabled,_amount,tsum::kCoinMax);Publish(_config+1,_medalEnabled,_medalAmount,tsum::kMedalMax);}
}
- (BOOL)commitField:(UITextField *)field{
    if(!_config)return YES;
    BOOL medal=field==_medalField;UILabel *status=medal?_medalStatus:_status;
    const char *p=field.text.UTF8String;uint32_t n;
    if(!p||!tsum::parse(p,n,medal?tsum::kMedalMax:tsum::kCoinMax)){status.text=medal?@"0〜100,000,000の整数を入力":@"0〜200,000,000の整数を入力";status.textColor=UIColor.systemRedColor;return NO;}
    if(medal)_medalAmount=n;else _amount=n;
    field.text=[NSString stringWithFormat:@"%u",n];status.text=@"";[self publish];[self save];return YES;
}
- (void)done{
    UITextField *f=_medalField.isFirstResponder?_medalField:_field;
    if([self commitField:f])[f resignFirstResponder];
}
- (void)textFieldDidEndEditing:(UITextField *)field{[self commitField:field];}
- (void)closeMenu{
    BOOL coinOK=[self commitField:_field],medalOK=[self commitField:_medalField];
    if(!coinOK||!medalOK)return;
    [_surface endEditing:YES];_surface.panel.hidden=YES;_surface.launcher.hidden=NO;[_surface setNeedsLayout];
}
- (void)coinChanged{
    if(_coin.on&&![self commitField:_field]){[_coin setOn:NO animated:YES];return;}
    _enabled=_coin.on&&_config!=nullptr;[self publish];[self save];
}
- (void)medalChanged{
    if(_medal.on&&![self commitField:_medalField]){[_medal setOn:NO animated:YES];return;}
    _medalEnabled=_medal.on&&_config!=nullptr;[self publish];[self save];
}
- (void)coinPreset:(UIButton *)sender{
    _field.text=[NSString stringWithFormat:@"%ld",(long)sender.tag];[self commitField:_field];[_field resignFirstResponder];
}
- (void)medalPreset:(UIButton *)sender{
    _medalField.text=[NSString stringWithFormat:@"%ld",(long)sender.tag];[self commitField:_medalField];[_medalField resignFirstResponder];
}
- (void)keepChanged{_keep=_keepSwitch.on;[self save];}
- (void)privacyChanged{_privacy=_privacySwitch.on;[self save];[self refreshPrivacy];}
- (void)refreshPrivacy{_cover.hidden=!(_privacy&&(_inactive||_window.screen.isCaptured));}
- (void)active:(NSNotification *)n{(void)n;_inactive=NO;[self attach];}
- (void)inactive:(NSNotification *)n{(void)n;_inactive=YES;[self refreshPrivacy];}
- (void)windowChanged:(NSNotification *)n{(void)n;dispatch_async(dispatch_get_main_queue(),^{[self attach];});}
- (void)capture:(NSNotification *)n{(void)n;[self refreshPrivacy];}
@end

__attribute__((constructor)) static void TsumLoad(){
    dispatch_async(dispatch_get_main_queue(),^{static TsumController *controller;controller=[TsumController new];[controller start];});
}
