#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#include <mach-o/dyld.h>
#include <mach-o/loader.h>
#include <mach/machine.h>
#include <cstdint>
#include <cstring>
#include <cstdlib>
#include <cmath>
#include "CoinState.hpp"

namespace {
constexpr uintptr_t Site=0x1ab25c, Code=0x232c100, Config=0x2ba5af8;
constexpr uint32_t Branch=0x148603a9;
constexpr uint32_t Trampoline[]={0xf81f0ff0,0xb00043d0,0x912be210,0x88dffe10,0x36f80090,0x12007a01,0xf84107f0,0x1779fc51,0x0b090101,0xf84107f0,0x1779fc4e};
constexpr uintptr_t MedalSite=0x4b3968, MedalCode=0x232c140;
constexpr uint32_t MedalBranch=0x1479e1f6;
constexpr uint32_t MedalTrampoline[]={0xf81f0ff0,0xb00043d0,0x912bf210,0x88dffe10,0x36f80090,0x12007a01,0xf84107f0,0x17861e04,0xaa0003e1,0xf84107f0,0x17861e01};
constexpr uintptr_t ExpSite=0xa08a74,ExpCode=0x232c180;
constexpr uint32_t ExpBranch=0x14648dc3;
constexpr uint32_t ExpTrampoline[]={0xa9bf47f0,0xb00043d0,0x912c0210,0xc8dffe10,0xb6f801d0,0xb6f00130,0xb7f80194,0x12007a10,0x9bd07e91,0xb50000f1,0x9b107e81,0xd35ffc31,0xb5000091,0x14000006,0x12007a01,0x14000004,0x12b00001,0x14000002,0xaa1403e1,0xa8c147f0,0x179b722a};
constexpr uintptr_t ScoreSite=0xa07fb8,ScoreCode=0x232c200;
constexpr uint32_t ScoreBranch=0x14649092;
constexpr uint32_t ScoreTrampoline[]={0xa9bf47f0,0xb00043d0,0x912c2210,0xc8dffe10,0xb6f801d0,0xb6f00130,0xb7f80180,0x12007a10,0x9bd07c11,0xb50000f1,0x9b107c01,0xd35ffc31,0xb5000091,0x14000006,0x12007a01,0x14000004,0x12b00001,0x14000002,0xaa0003e1,0xa8c147f0,0x179b6f5b};
constexpr uintptr_t TimerSite=0x9f410c,TimerCode=0x232c280;
constexpr uint32_t TimerBranch=0x1464e05d;
constexpr uint32_t TimerTrampoline[]={0xf81f0ff0,0xb00043d0,0x912c4210,0x88dffe10,0x340000b0,0x37000050,0x14000004,0x1e2703e0,0x14000002,0x1e293800,0xf84107f0,0x179b1f99};
constexpr uintptr_t GachaSite=0x9c4a10,GachaCode=0x232c340;
constexpr uint32_t GachaBranch=0x14659e4c;
// Select the path once; the enabled path relocates the original intervening
// instructions together with the five supplied changes, preserving local branches.
constexpr uint32_t GachaTrampoline[]={0xf81f0ff0,0xb00043d0,0x912c6210,0x88dffe10,0x34000330,0xf84107f0,0xf94007e0,0x52800001,0x979aab26,0xd503201f,0xf94007e0,0xb4000100,0xb9400808,0x71000508,0xb9000808,0x54000081,0xf9400008,0xf9400508,0xd63f0100,0xb4000133,0xb9400a68,0x71000508,0xb9000a68,0x540000a1,0xf9400268,0xf9400508,0xaa1303e0,0xd63f0100,0x179a61b8,0xf84107f0,0xaa1603e0,0xaa1403e1,0x97809c17,0xaa0003f4,0x179a6196};
// This site increments the decoded per-event counter by one.
constexpr uintptr_t TsumExpSite=0x9fab40,TsumExpCode=0x232c400;
constexpr uint32_t TsumExpBranch=0x1464c630;
constexpr uint32_t TsumExpTrampoline[]={0xf81f0ff0,0xb00043d0,0x912c7210,0x88dffe10,0x36f800f0,0x37f800ca,0x12007a10,0x0b100141,0x36f80081,0x12b00001,0x14000002,0x11000541,0xf84107f0,0x179b39c4};
constexpr uintptr_t SpeedSite=0x18a4f74,SpeedCode=0x232c440;
constexpr uint32_t SpeedBranch=0x142a1d33;
constexpr uint32_t SpeedTrampoline[]={0xf81f0ff0,0xb00043d0,0x912c8210,0x88dffe10,0x34000070,0x1e270200,0x14000002,0xbd401260,0xf84107f0,0x17d5e2c5};
constexpr float SpeedValues[]={1.5f,2.f,3.f,4.f,5.f,6.f,7.f,8.f,9.f,10.f};
constexpr NSUInteger SpeedCount=sizeof(SpeedValues)/sizeof(SpeedValues[0]);
constexpr uintptr_t MyTsumSite=0x9f3d0c,MyTsumCode=0x232c480;
constexpr uint32_t MyTsumBranch=0x1464e1dd;
// Restore SP before either load, since the original instruction is SP-relative.
constexpr uint32_t MyTsumTrampoline[]={0xf81f0ff0,0xb00043d0,0x912c9210,0x88dffe10,0x34000090,0xf84107f0,0xb9419a61,0x179b1e1d,0xf84107f0,0xb9400fe1,0x179b1e1a};
constexpr uintptr_t MatchSkipStartSite=0x9f16ac,MatchSkipStartCode=0x232c4c0;
constexpr uint32_t MatchSkipStartBranch=0x1464eb85;
constexpr uint32_t MatchSkipStartTrampoline[]={0xf81f0ff0,0xb00043d0,0x912c4210,0x88dffe10,0x36000090,0x36080070,0xf84107f0,0x179b148d,0xf84107f0,0x54000040,0x179b148a,0x179b1471};
constexpr uintptr_t MatchSkipDelaySite=0x9f5588,MatchSkipDelayCode=0x232c500;
constexpr uint32_t MatchSkipDelayBranch=0x1464dbde;
constexpr uint32_t MatchSkipDelayTrampoline[]={0xf81f0ff0,0xb00043d0,0x912c4210,0x88dffe10,0x36000090,0x36080070,0x1e2703e1,0x14000002,0x1e211001,0xf84107f0,0x179b2419};
constexpr uintptr_t InfiniteFeverSite=0x4e2bc4,InfiniteFeverCode=0x232c540;
constexpr uint32_t InfiniteFeverBranch=0x1479265f;
constexpr uint32_t InfiniteFeverTrampoline[]={0xf81f0ff0,0xb00043d0,0x912ca210,0x88dffe10,0x34000050,0x14000002,0x1e283800,0xf84107f0,0x1786d99a};
constexpr uintptr_t InstantFeverSite=0x4e2a7c,InstantFeverCode=0x232c580;
constexpr uint32_t InstantFeverBranch=0x147926c1;
constexpr uint32_t InstantFeverTrampoline[]={0xf81f0ff0,0xb00043d0,0x912cb210,0x88dffe10,0x34000070,0xf84107f0,0x1786d93a,0xf84107f0,0x5400004c,0x1786d93c,0x1786d936};
NSString *const Pref=@"autocat.tsum.native.v1";
constexpr CGFloat W=340, TitleH=40, ControlH=36, HeaderH=84, ContentH=308, FooterH=94, ActionH=52, ActionY=HeaderH+ContentH+FooterH, H=ActionY+ActionH, Side=48;
UIColor *Accent(){return [UIColor colorWithRed:.78 green:.72 blue:1 alpha:1];}
UIColor *Ink(){return [UIColor colorWithRed:.98 green:.96 blue:1 alpha:1];}
uint32_t *ConfigPointer(){
    NSBundle *bundle=NSBundle.mainBundle;
    if(![bundle.bundleIdentifier isEqualToString:@"com.linecorp.LGTMTM"] || ![[bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] isEqualToString:@"13.1.0"]) return nullptr;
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
            if(std::strncmp(s->segname,"__TEXT",16)==0&&s->fileoff==0&&s->vmsize>=InstantFeverCode+sizeof(InstantFeverTrampoline))textBase=s->vmaddr;
            if(std::strncmp(s->segname,"__DATA",16)==0&&(s->initprot&2)&&textBase){
                auto *sec=reinterpret_cast<const section_64 *>(s+1);
                for(uint32_t j=0;j<s->nsects;j++)if(std::strncmp(sec[j].sectname,"__tsumcfg",16)==0&&sec[j].addr==textBase+Config&&sec[j].size==56&&(sec[j].flags&SECTION_TYPE)==S_ZEROFILL&&s->vmsize>=56&&sec[j].addr>=s->vmaddr&&sec[j].addr-s->vmaddr<=s->vmsize-56)valid=true;
            }
        }
        p+=lc->cmdsize;
    }
    if(p!=end||!valid||!textBase)return nullptr;
    auto base=reinterpret_cast<uintptr_t>(h);
    if(*reinterpret_cast<const uint32_t *>(base+Site)!=Branch||std::memcmp(reinterpret_cast<const void *>(base+Code),Trampoline,sizeof(Trampoline))||*reinterpret_cast<const uint32_t *>(base+MedalSite)!=MedalBranch||std::memcmp(reinterpret_cast<const void *>(base+MedalCode),MedalTrampoline,sizeof(MedalTrampoline))||*reinterpret_cast<const uint32_t *>(base+ExpSite)!=ExpBranch||std::memcmp(reinterpret_cast<const void *>(base+ExpCode),ExpTrampoline,sizeof(ExpTrampoline))||*reinterpret_cast<const uint32_t *>(base+ScoreSite)!=ScoreBranch||std::memcmp(reinterpret_cast<const void *>(base+ScoreCode),ScoreTrampoline,sizeof(ScoreTrampoline))||*reinterpret_cast<const uint32_t *>(base+TimerSite)!=TimerBranch||std::memcmp(reinterpret_cast<const void *>(base+TimerCode),TimerTrampoline,sizeof(TimerTrampoline))||*reinterpret_cast<const uint32_t *>(base+GachaSite)!=GachaBranch||std::memcmp(reinterpret_cast<const void *>(base+GachaCode),GachaTrampoline,sizeof(GachaTrampoline))||*reinterpret_cast<const uint32_t *>(base+TsumExpSite)!=TsumExpBranch||std::memcmp(reinterpret_cast<const void *>(base+TsumExpCode),TsumExpTrampoline,sizeof(TsumExpTrampoline))||*reinterpret_cast<const uint32_t *>(base+SpeedSite)!=SpeedBranch||std::memcmp(reinterpret_cast<const void *>(base+SpeedCode),SpeedTrampoline,sizeof(SpeedTrampoline))||*reinterpret_cast<const uint32_t *>(base+MyTsumSite)!=MyTsumBranch||std::memcmp(reinterpret_cast<const void *>(base+MyTsumCode),MyTsumTrampoline,sizeof(MyTsumTrampoline))||*reinterpret_cast<const uint32_t *>(base+MatchSkipStartSite)!=MatchSkipStartBranch||std::memcmp(reinterpret_cast<const void *>(base+MatchSkipStartCode),MatchSkipStartTrampoline,sizeof(MatchSkipStartTrampoline))||*reinterpret_cast<const uint32_t *>(base+MatchSkipDelaySite)!=MatchSkipDelayBranch||std::memcmp(reinterpret_cast<const void *>(base+MatchSkipDelayCode),MatchSkipDelayTrampoline,sizeof(MatchSkipDelayTrampoline))||*reinterpret_cast<const uint32_t *>(base+InfiniteFeverSite)!=InfiniteFeverBranch||std::memcmp(reinterpret_cast<const void *>(base+InfiniteFeverCode),InfiniteFeverTrampoline,sizeof(InfiniteFeverTrampoline))||*reinterpret_cast<const uint32_t *>(base+InstantFeverSite)!=InstantFeverBranch||std::memcmp(reinterpret_cast<const void *>(base+InstantFeverCode),InstantFeverTrampoline,sizeof(InstantFeverTrampoline)))return nullptr;
    return reinterpret_cast<uint32_t *>(base+Config);
}
void Publish(uint32_t *ptr,bool enabled,uint32_t amount,uint32_t max){if(ptr)__atomic_store_n(ptr,tsum::pack(enabled,amount,max),__ATOMIC_RELEASE); }
}

// A secure canvas is only a display container, never an input target.
// Do not disable userInteractionEnabled: the actual menu is a descendant.
@interface TsumSecureCanvasHost : UITextField
@end
@implementation TsumSecureCanvasHost
- (BOOL)canBecomeFirstResponder{return NO;}
- (BOOL)becomeFirstResponder{return NO;}
@end

@interface TsumSurface : UIView
@property(nonatomic,strong) UIView *panel;
@property(nonatomic,strong) UIButton *launcher;
@property(nonatomic) CGPoint anchor;
@property(nonatomic) BOOL placed;
- (void)layoutMenu;
- (BOOL)setCaptureProtection:(BOOL)enabled;
@end
@implementation TsumSurface {
    UITextField *_secureField;
    UIView *_secureCanvas;
}
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit=[super hitTest:point withEvent:event];
    if(hit==self.launcher||hit==self.panel||[hit isDescendantOfView:self.launcher]||[hit isDescendantOfView:self.panel])return hit;
    return nil;
}
- (void)safeAreaInsetsDidChange{[super safeAreaInsetsDidChange];[self setNeedsLayout];}
- (BOOL)setCaptureProtection:(BOOL)enabled {
    if (enabled == (_secureCanvas != nil)) return YES;
    [self endEditing:YES];

    if (enabled) {
        UITextField *field = [[TsumSecureCanvasHost alloc] initWithFrame:self.bounds];
        field.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        field.backgroundColor = UIColor.clearColor;
        field.textColor = UIColor.clearColor;
        field.isAccessibilityElement = NO;
        field.secureTextEntry = YES;
        field.text = @" ";
        [self addSubview:field];
        [field layoutIfNeeded];

        // UIKit currently excludes this text-input canvas from system captures.
        // Its class and capture behavior are implementation details.
        Class canvasClass = NSClassFromString(@"_UITextLayoutCanvasView");
        UIView *canvas = nil;
        for (UIView *subview in field.subviews) {
            if (canvasClass && [subview isKindOfClass:canvasClass]) {
                canvas = subview;
                break;
            }
        }
        if (!canvas) {
            [field removeFromSuperview];
            return NO;
        }

        canvas.userInteractionEnabled = YES;
        [canvas addSubview:self.launcher];
        [canvas addSubview:self.panel];
        _secureCanvas = canvas;
        _secureField = field;
    } else {
        [self addSubview:self.launcher];
        [self addSubview:self.panel];
        [_secureField resignFirstResponder];
        [_secureField removeFromSuperview];
        _secureCanvas = nil;
        _secureField = nil;
    }
    [self layoutMenu];
    return YES;
}

- (void)layoutSubviews{
    [super layoutSubviews];
    [self layoutMenu];
}
- (void)layoutMenu{
    if(!self.panel||!self.launcher)return;
    if(_secureCanvas){[_secureField layoutIfNeeded];_secureCanvas.frame=_secureField.bounds;}
    CGRect safe=CGRectInset(UIEdgeInsetsInsetRect(self.bounds,self.safeAreaInsets),8,8);
    if(CGRectIsEmpty(safe))return;
    UIView *v=self.panel.hidden?self.launcher:self.panel;
    CGFloat scale=v==self.panel?MIN(.90,MIN(safe.size.width/W,safe.size.height/H)):MIN(1.,MIN(safe.size.width/Side,safe.size.height/Side));
    v.transform=CGAffineTransformMakeScale(scale,scale);
    CGSize z=CGSizeMake(v.bounds.size.width*scale,v.bounds.size.height*scale);
    if(!self.placed){self.anchor=CGPointMake(CGRectGetMaxX(safe),CGRectGetMidY(safe)-Side/2);self.placed=YES;}
    CGPoint a=self.anchor;
    a.x=MIN(CGRectGetMaxX(safe),MAX(CGRectGetMinX(safe)+z.width,a.x));
    a.y=MIN(CGRectGetMaxY(safe)-z.height,MAX(CGRectGetMinY(safe),a.y));
    self.anchor=a;v.center=[self convertPoint:CGPointMake(a.x-z.width/2,a.y+z.height/2) toView:v.superview];
}
@end

@interface TsumController:NSObject<UITextFieldDelegate,UIGestureRecognizerDelegate>
- (void)start;
@end
@implementation TsumController{
    TsumSurface *_surface;
    UIScrollView *_scroll;
    NSArray<UIView *> *_pages;
    NSArray<UIButton *> *_tabs;
    NSArray<UIButton *> *_coinPresets,*_medalPresets,*_expPresets,*_factorPresets,*_scorePresets,*_scoreFactorPresets,*_tsumExpPresets;
    UIImageView *_launcherAnimation;
    UIPanGestureRecognizer *_panelDrag;
    CGPoint _lastHold;
    NSUInteger _pageIndex;
    UITextField *_field,*_medalField,*_expField,*_factorField,*_scoreField,*_scoreFactorField,*_tsumExpField;
    UISwitch *_coin,*_medal,*_expSwitch,*_factorSwitch,*_scoreSwitch,*_scoreFactorSwitch,*_instantSwitch,*_freezeSwitch,*_gachaSwitch,*_tsumExpSwitch,*_speedSwitch,*_myTsumSwitch,*_matchSkipSwitch,*_infiniteFeverSwitch,*_instantFeverSwitch,*_keepSwitch,*_privacySwitch;
    UIButton *_speedBack,*_speedForward;
    UILabel *_speedValue;
    UILabel *_status,*_medalStatus,*_expStatus,*_factorStatus,*_scoreStatus,*_scoreFactorStatus,*_tsumExpStatus;
    UIButton *_allOffButton,*_resetButton;
    UILabel *_summary;
    __weak UIWindow *_window;
    UILabel *_privacyLabel;
    uint32_t *_config;
    uint32_t _amount,_medalAmount,_expAmount,_factor,_expMode,_scoreAmount,_scoreFactor,_scoreMode,_timerMode,_tsumExpFactor,_speedIndex;
    BOOL _enabled,_medalEnabled,_keep,_privacy,_gachaEnabled,_tsumExpEnabled,_speedEnabled,_myTsumEnabled,_infiniteFeverEnabled,_instantFeverEnabled;
}
- (UILabel *)label:(NSString *)name frame:(CGRect)frame size:(CGFloat)size{
    UILabel *v=[[UILabel alloc]initWithFrame:frame];v.text=name;v.textColor=Ink();v.font=[UIFont boldSystemFontOfSize:size];return v;
}
- (UILabel *)smallLabel:(NSString *)name frame:(CGRect)frame{
    UILabel *l=[self label:name frame:frame size:13];l.adjustsFontSizeToFitWidth=YES;l.minimumScaleFactor=.72;return l;
}
- (UIButton *)button:(NSString *)name frame:(CGRect)frame action:(SEL)action type:(UIButtonType)type{
    UIButton *b=[UIButton buttonWithType:type];b.frame=frame;b.layer.cornerRadius=8;
    b.backgroundColor=[UIColor colorWithRed:.21 green:.16 blue:.33 alpha:.94];
    b.titleLabel.font=[UIFont boldSystemFontOfSize:14];[b setTitle:name forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];[b setTitleColor:[UIColor colorWithWhite:.8 alpha:.46] forState:UIControlStateDisabled];
    if(action)[b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];return b;
}
- (UIButton *)button:(NSString *)name frame:(CGRect)frame action:(SEL)action{
    return [self button:name frame:frame action:action type:UIButtonTypeSystem];
}
- (UIButton *)outlinedChoice:(NSString *)name frame:(CGRect)frame action:(SEL)action{
    UIButton *b=[self button:name frame:frame action:action type:UIButtonTypeCustom];b.layer.borderColor=Accent().CGColor;
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateSelected];[b setTitleColor:Accent() forState:UIControlStateHighlighted];
    [b setTitleColor:Accent() forState:(UIControlStateSelected|UIControlStateHighlighted)];return b;
}
- (void)styleChoice:(UIButton *)b selected:(BOOL)selected{b.selected=selected;b.layer.borderWidth=selected?1.5:0;}
- (UISwitch *)switchFor:(NSString *)name right:(CGFloat)right centerY:(CGFloat)y container:(UIView *)container action:(SEL)action value:(BOOL)value{
    UISwitch *s=[[UISwitch alloc]initWithFrame:CGRectZero];CGSize size=s.intrinsicContentSize;
    s.frame=CGRectMake(right-size.width,y-size.height/2,size.width,size.height);
    s.accessibilityLabel=name;s.onTintColor=Accent();s.tintColor=[Accent() colorWithAlphaComponent:.72];s.on=value;
    if(action)[s addTarget:self action:action forControlEvents:UIControlEventValueChanged];[container addSubview:s];return s;
}
- (UISwitch *)switchRow:(NSString *)name y:(CGFloat)y in:(UIView *)page action:(SEL)action value:(BOOL)value{
    UIView *surface=[[UIView alloc]initWithFrame:CGRectMake(8,y,W-16,40)];
    surface.backgroundColor=[UIColor colorWithRed:.14 green:.10 blue:.23 alpha:.47];surface.layer.cornerRadius=7;[page addSubview:surface];
    UISwitch *s=[self switchFor:name right:316 centerY:20 container:surface action:action value:value];
    [surface addSubview:[self label:name frame:CGRectMake(8,0,CGRectGetMinX(s.frame)-14,40) size:15]];return s;
}
- (void)save{
    [self refreshSummary];
    NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    if(!_keep){[d removeObjectForKey:Pref];return;}
    [d setObject:@{@"keep":@YES,@"enabled":@(_enabled),@"amount":@(_amount),@"medalEnabled":@(_medalEnabled),@"medalAmount":@(_medalAmount),@"expAmount":@(_expAmount),@"expFactor":@(_factor),@"expMode":@(_expMode),@"scoreAmount":@(_scoreAmount),@"scoreFactor":@(_scoreFactor),@"scoreMode":@(_scoreMode),@"timerMode":@(_timerMode),@"gachaEnabled":@(_gachaEnabled),@"tsumExpEnabled":@(_tsumExpEnabled),@"tsumExpFactor":@(_tsumExpFactor),@"speedEnabled":@(_speedEnabled),@"speedIndex":@(_speedIndex),@"myTsumEnabled":@(_myTsumEnabled),@"infiniteFeverEnabled":@(_infiniteFeverEnabled),@"instantFeverEnabled":@(_instantFeverEnabled),@"privacy":@(_privacy),@"page":@(_pageIndex)} forKey:Pref];
}
- (void)load{
    _keep=YES;_pageIndex=0;_amount=5;_medalAmount=5;_expAmount=10000;_factor=1000;_expMode=0;_scoreAmount=1000000;_scoreFactor=2;_scoreMode=0;_timerMode=0;_gachaEnabled=NO;_tsumExpEnabled=NO;_tsumExpFactor=1000;_speedEnabled=NO;_speedIndex=0;_myTsumEnabled=NO;_infiniteFeverEnabled=NO;_instantFeverEnabled=NO;
    NSDictionary *d=[NSUserDefaults.standardUserDefaults dictionaryForKey:Pref];
    if(![d[@"keep"] isKindOfClass:NSNumber.class]||![d[@"keep"] boolValue])return;
    NSNumber *amount=d[@"amount"];
    if([amount isKindOfClass:NSNumber.class]&&amount.longLongValue>=0&&amount.longLongValue<=tsum::kCoinMax)_amount=amount.unsignedIntValue;
    _enabled=[d[@"enabled"] isKindOfClass:NSNumber.class]&&[d[@"enabled"] boolValue];
    NSNumber *medal=d[@"medalAmount"];
    if([medal isKindOfClass:NSNumber.class]&&medal.longLongValue>=0&&medal.longLongValue<=tsum::kMedalMax)_medalAmount=medal.unsignedIntValue;
    _medalEnabled=[d[@"medalEnabled"] isKindOfClass:NSNumber.class]&&[d[@"medalEnabled"] boolValue];
    NSNumber *exp=d[@"expAmount"],*factor=d[@"expFactor"],*mode=d[@"expMode"];
    if([exp isKindOfClass:NSNumber.class]&&exp.longLongValue>=0&&exp.longLongValue<=tsum::kExpMax)_expAmount=exp.unsignedIntValue;
    if([factor isKindOfClass:NSNumber.class]&&factor.longLongValue>=0&&factor.longLongValue<=tsum::kFactorMax)_factor=factor.unsignedIntValue;
    if([mode isKindOfClass:NSNumber.class]&&mode.longLongValue>=0&&mode.longLongValue<=2)_expMode=mode.unsignedIntValue;
    NSNumber *score=d[@"scoreAmount"],*sf=d[@"scoreFactor"],*sm=d[@"scoreMode"];
    if([score isKindOfClass:NSNumber.class]&&score.longLongValue>=0&&score.longLongValue<=tsum::kMax)_scoreAmount=score.unsignedIntValue;
    if([sf isKindOfClass:NSNumber.class]&&sf.longLongValue>=0&&sf.longLongValue<=tsum::kMax)_scoreFactor=sf.unsignedIntValue;
    if([sm isKindOfClass:NSNumber.class]&&sm.longLongValue>=0&&sm.longLongValue<=2)_scoreMode=sm.unsignedIntValue;
    NSNumber *tm=d[@"timerMode"];if([tm isKindOfClass:NSNumber.class]&&tm.longLongValue>=0&&tm.longLongValue<=3)_timerMode=tm.unsignedIntValue;
    _gachaEnabled=[d[@"gachaEnabled"] isKindOfClass:NSNumber.class]&&[d[@"gachaEnabled"] boolValue];
    NSNumber *te=d[@"tsumExpFactor"];if([te isKindOfClass:NSNumber.class]&&te.longLongValue>=0&&te.longLongValue<=tsum::kMax)_tsumExpFactor=te.unsignedIntValue;
    _tsumExpEnabled=[d[@"tsumExpEnabled"] isKindOfClass:NSNumber.class]&&[d[@"tsumExpEnabled"] boolValue];
    NSNumber *speedIndex=d[@"speedIndex"];
    if([speedIndex isKindOfClass:NSNumber.class]&&speedIndex.longLongValue>=0&&speedIndex.longLongValue<(long long)SpeedCount)_speedIndex=speedIndex.unsignedIntValue;
    _speedEnabled=[d[@"speedEnabled"] isKindOfClass:NSNumber.class]&&[d[@"speedEnabled"] boolValue];
    _myTsumEnabled=[d[@"myTsumEnabled"] isKindOfClass:NSNumber.class]&&[d[@"myTsumEnabled"] boolValue];
    _infiniteFeverEnabled=[d[@"infiniteFeverEnabled"] isKindOfClass:NSNumber.class]&&[d[@"infiniteFeverEnabled"] boolValue];
    _instantFeverEnabled=[d[@"instantFeverEnabled"] isKindOfClass:NSNumber.class]&&[d[@"instantFeverEnabled"] boolValue];
    _privacy=[d[@"privacy"] isKindOfClass:NSNumber.class]&&[d[@"privacy"] boolValue];
    NSNumber *page=d[@"page"];
    if([page isKindOfClass:NSNumber.class]&&page.longLongValue>=0&&page.longLongValue<3)_pageIndex=(NSUInteger)page.longLongValue;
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
- (UITextField *)amountField:(uint32_t)value y:(CGFloat)y in:(UIView *)page{
    UITextField *f=[[UITextField alloc]initWithFrame:CGRectMake(16,y+43,308,36)];
    f.borderStyle=UITextBorderStyleRoundedRect;f.textColor=UIColor.whiteColor;f.font=[UIFont systemFontOfSize:15];
    f.backgroundColor=[UIColor colorWithRed:.16 green:.12 blue:.27 alpha:.96];f.layer.cornerRadius=7;
    f.text=[NSString stringWithFormat:@"%u",value];f.keyboardType=UIKeyboardTypeNumberPad;f.returnKeyType=UIReturnKeyDone;
    f.autocorrectionType=UITextAutocorrectionTypeNo;f.spellCheckingType=UITextSpellCheckingTypeNo;f.delegate=self;f.enabled=_config!=nullptr;[page addSubview:f];
    [f addTarget:self action:@selector(fieldFocused:) forControlEvents:UIControlEventEditingDidBegin];
    [f addTarget:self action:@selector(clampEditedField:) forControlEvents:UIControlEventEditingChanged];
    UIToolbar *bar=[[UIToolbar alloc]initWithFrame:CGRectMake(0,0,320,44)];bar.items=@[[[UIBarButtonItem alloc]initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],[[UIBarButtonItem alloc]initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(done)]];f.inputAccessoryView=bar;return f;
}
- (NSArray<UIButton *> *)addPresets:(NSArray<NSString *> *)names values:(NSArray<NSNumber *> *)values y:(CGFloat)y in:(UIView *)page action:(SEL)action{
    constexpr CGFloat gap=7,width=(308-2*gap)/3;
    NSMutableArray<UIButton *> *buttons=[NSMutableArray arrayWithCapacity:names.count];
    for(NSUInteger i=0;i<names.count;i++){
        UIButton *b=[self outlinedChoice:names[i] frame:CGRectMake(16+(i%3)*(width+gap),y+89+(i/3)*43,width,36) action:action];
        b.tag=values[i].integerValue;b.enabled=_config!=nullptr;[page addSubview:b];[buttons addObject:b];
    }return [buttons copy];
}
- (void)refreshPresets{
    for(UIButton *b in _coinPresets)[self styleChoice:b selected:(uint32_t)b.tag==_amount];
    for(UIButton *b in _medalPresets)[self styleChoice:b selected:(uint32_t)b.tag==_medalAmount];
    for(UIButton *b in _expPresets)[self styleChoice:b selected:(uint32_t)b.tag==_expAmount];
    for(UIButton *b in _factorPresets)[self styleChoice:b selected:(uint32_t)b.tag==_factor];
    for(UIButton *b in _scorePresets)[self styleChoice:b selected:(uint32_t)b.tag==_scoreAmount];
    for(UIButton *b in _scoreFactorPresets)[self styleChoice:b selected:(uint32_t)b.tag==_scoreFactor];
    for(UIButton *b in _tsumExpPresets)[self styleChoice:b selected:(uint32_t)b.tag==_tsumExpFactor];
}
- (void)selectPage:(UIButton *)sender{
    if(sender.tag<0||sender.tag>=3)return;
    [_surface endEditing:YES];_pageIndex=(NSUInteger)sender.tag;
    _scroll.contentInset=UIEdgeInsetsZero;_scroll.verticalScrollIndicatorInsets=UIEdgeInsetsZero;
    for(UIView *page in _pages)page.hidden=page.tag!=sender.tag;
    _scroll.contentSize=_pages[_pageIndex].bounds.size;[_scroll setContentOffset:CGPointZero animated:NO];
    for(UIButton *tab in _tabs)[self styleChoice:tab selected:tab==sender];
    [self save];
}
- (void)fieldFocused:(UITextField *)sender{
    CGRect rect=[_scroll convertRect:sender.bounds fromView:sender];[_scroll scrollRectToVisible:CGRectInset(rect,0,-9) animated:YES];
}
- (void)buildUI{
    _surface=[[TsumSurface alloc]initWithFrame:CGRectZero];_surface.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;_surface.backgroundColor=UIColor.clearColor;
    UIView *p=[[UIView alloc]initWithFrame:CGRectMake(0,0,W,H)];p.hidden=YES;p.backgroundColor=UIColor.clearColor;p.layer.cornerRadius=16;p.clipsToBounds=YES;p.layer.borderColor=[Accent() colorWithAlphaComponent:.54].CGColor;p.layer.borderWidth=1;
    _surface.panel=p;[_surface addSubview:p];
    UIVisualEffectView *blur=[[UIVisualEffectView alloc]initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];blur.frame=CGRectMake(0,0,W,ActionY);blur.clipsToBounds=YES;blur.userInteractionEnabled=NO;[p addSubview:blur];
    UIView *shade=[[UIView alloc]initWithFrame:blur.contentView.bounds];shade.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;shade.backgroundColor=[UIColor colorWithRed:.09 green:.06 blue:.16 alpha:.56];shade.userInteractionEnabled=NO;[blur.contentView addSubview:shade];
    UIView *header=[[UIView alloc]initWithFrame:CGRectMake(0,0,W,HeaderH)];header.backgroundColor=[UIColor colorWithRed:.14 green:.10 blue:.24 alpha:.64];[p addSubview:header];
    UILabel *title=[self label:@"AUTOCAT JP" frame:CGRectMake(16,0,308,TitleH) size:17];title.textAlignment=NSTextAlignmentCenter;[header addSubview:title];
    NSMutableArray<UIButton *> *tabs=[NSMutableArray arrayWithCapacity:3];constexpr CGFloat tabWidth=(308-14)/3;
    for(NSInteger i=0;i<3;i++){UIButton *tab=[self outlinedChoice:[NSString stringWithFormat:@"%ld",(long)i+1] frame:CGRectMake(16+i*(tabWidth+7),TitleH,tabWidth,ControlH) action:@selector(selectPage:)];tab.tag=i;[header addSubview:tab];[tabs addObject:tab];}_tabs=[tabs copy];
    _scroll=[[UIScrollView alloc]initWithFrame:CGRectMake(0,HeaderH,W,ContentH)];_scroll.clipsToBounds=YES;_scroll.autoresizingMask=UIViewAutoresizingFlexibleHeight;_scroll.keyboardDismissMode=UIScrollViewKeyboardDismissModeInteractive;_scroll.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;[p addSubview:_scroll];
    UIView *a=[[UIView alloc]initWithFrame:CGRectMake(0,0,W,1535)],*b=[[UIView alloc]initWithFrame:CGRectMake(0,0,W,330)],*c=[[UIView alloc]initWithFrame:CGRectMake(0,0,W,ContentH)];
    _pages=@[a,b,c];for(NSUInteger i=0;i<_pages.count;i++){_pages[i].tag=i;[_scroll addSubview:_pages[i]];}
    _coin=[self switchRow:@"コイン指定" y:6 in:a action:@selector(coinChanged) value:_enabled];
    _field=[self amountField:_amount y:6 in:a];_field.accessibilityLabel=@"コイン指定";
    _coinPresets=[self addPresets:@[@"100万",@"1000万",@"5000万",@"1億",@"2億"] values:@[@1000000,@10000000,@50000000,@100000000,@200000000] y:6 in:a action:@selector(coinPreset:)];
    _status=[self smallLabel:@"" frame:CGRectMake(16,181,308,22)];[a addSubview:_status];
    _medal=[self switchRow:@"メダル指定" y:209 in:a action:@selector(medalChanged) value:_medalEnabled];
    _medalField=[self amountField:_medalAmount y:209 in:a];_medalField.accessibilityLabel=@"メダル指定";
    _medalPresets=[self addPresets:@[@"10万",@"50万",@"100万"] values:@[@100000,@500000,@1000000] y:209 in:a action:@selector(medalPreset:)];
    _medalStatus=[self smallLabel:@"" frame:CGRectMake(16,341,308,22)];[a addSubview:_medalStatus];
    _expSwitch=[self switchRow:@"プレイヤーランクEXP数指定" y:369 in:a action:@selector(expChanged) value:_expMode==1];
    _expField=[self amountField:_expAmount y:369 in:a];_expField.accessibilityLabel=@"プレイヤーランクEXP数指定";
    _expPresets=[self addPresets:@[@"1万",@"10万",@"100万",@"1000万"] values:@[@10000,@100000,@1000000,@10000000] y:369 in:a action:@selector(expPreset:)];
    _expStatus=[self smallLabel:@"" frame:CGRectMake(16,544,308,22)];[a addSubview:_expStatus];
    _factorSwitch=[self switchRow:@"プレイヤーランクEXP倍率指定" y:572 in:a action:@selector(factorChanged) value:_expMode==2];
    _factorField=[self amountField:_factor y:572 in:a];_factorField.accessibilityLabel=@"プレイヤーランクEXP倍率指定";
    _factorPresets=[self addPresets:@[@"1000倍",@"2500倍",@"5000倍",@"1万倍"] values:@[@1000,@2500,@5000,@10000] y:572 in:a action:@selector(factorPreset:)];
    _factorStatus=[self smallLabel:@"" frame:CGRectMake(16,747,308,22)];[a addSubview:_factorStatus];
    _tsumExpSwitch=[self switchRow:@"ツムEXP倍率指定" y:780 in:a action:@selector(tsumExpChanged) value:_tsumExpEnabled];
    _tsumExpField=[self amountField:_tsumExpFactor y:780 in:a];_tsumExpField.accessibilityLabel=@"ツムEXP倍率指定";
    _tsumExpPresets=[self addPresets:@[@"1000倍",@"2500倍",@"5000倍",@"1万倍"] values:@[@1000,@2500,@5000,@10000] y:780 in:a action:@selector(tsumExpPreset:)];
    _tsumExpStatus=[self smallLabel:@"" frame:CGRectMake(16,955,308,22)];[a addSubview:_tsumExpStatus];
    _speedSwitch=[self switchRow:@"倍速指定" y:983 in:a action:@selector(speedChanged) value:_speedEnabled];
    [a addSubview:[self smallLabel:@"倍率" frame:CGRectMake(16,1029,124,36)]];
    _speedBack=[self button:@"<" frame:CGRectMake(146,1029,40,36) action:@selector(adjustSpeed:)];
    _speedBack.tag=-1;_speedBack.accessibilityLabel=@"倍速を下げる";[a addSubview:_speedBack];
    _speedValue=[self label:@"" frame:CGRectMake(193,1029,82,36) size:15];
    _speedValue.textAlignment=NSTextAlignmentCenter;_speedValue.font=[UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightMedium];[a addSubview:_speedValue];
    _speedForward=[self button:@">" frame:CGRectMake(284,1029,40,36) action:@selector(adjustSpeed:)];
    _speedForward.tag=1;_speedForward.accessibilityLabel=@"倍速を上げる";[a addSubview:_speedForward];
    [self refreshSpeed];
    _scoreSwitch=[self switchRow:@"スコア数指定" y:1080 in:a action:@selector(scoreChanged) value:_scoreMode==1];
    _scoreField=[self amountField:_scoreAmount y:1080 in:a];_scoreField.accessibilityLabel=@"スコア数指定";
    _scorePresets=[self addPresets:@[@"100万",@"1000万",@"1億",@"10億",@"Max"] values:@[@1000000,@10000000,@100000000,@1000000000,@2147483647] y:1080 in:a action:@selector(scorePreset:)];
    _scoreStatus=[self smallLabel:@"" frame:CGRectMake(16,1255,308,22)];[a addSubview:_scoreStatus];
    _scoreFactorSwitch=[self switchRow:@"スコア倍率指定" y:1283 in:a action:@selector(scoreFactorChanged) value:_scoreMode==2];
    _scoreFactorField=[self amountField:_scoreFactor y:1283 in:a];_scoreFactorField.accessibilityLabel=@"スコア倍率指定";
    _scoreFactorPresets=[self addPresets:@[@"2倍",@"10倍",@"100倍",@"1000倍",@"1万倍",@"10万倍",@"100万倍"] values:@[@2,@10,@100,@1000,@10000,@100000,@1000000] y:1283 in:a action:@selector(scoreFactorPreset:)];
    _scoreFactorStatus=[self smallLabel:@"" frame:CGRectMake(16,1501,308,22)];[a addSubview:_scoreFactorStatus];
    _freezeSwitch=[self switchRow:@"時間停止" y:6 in:b action:@selector(freezeChanged) value:_timerMode==2];
    _instantSwitch=[self switchRow:@"即終了" y:51 in:b action:@selector(instantChanged) value:_timerMode==1];
    _myTsumSwitch=[self switchRow:@"マイツムのみ落下" y:96 in:b action:@selector(myTsumChanged) value:_myTsumEnabled];
    _matchSkipSwitch=[self switchRow:@"試合スキップ" y:141 in:b action:@selector(matchSkipChanged) value:_timerMode==3];
    _infiniteFeverSwitch=[self switchRow:@"無限フィーバー" y:186 in:b action:@selector(infiniteFeverChanged) value:_infiniteFeverEnabled];
    _instantFeverSwitch=[self switchRow:@"即フィーバー" y:231 in:b action:@selector(instantFeverChanged) value:_instantFeverEnabled];
    _gachaSwitch=[self switchRow:@"ガチャスキップ" y:276 in:b action:@selector(gachaChanged) value:_gachaEnabled];
    _summary=[self label:@"" frame:CGRectMake(16,10,W-32,30) size:16];_summary.textAlignment=NSTextAlignmentCenter;[c addSubview:_summary];
    [c addSubview:[self smallLabel:@"一括操作" frame:CGRectMake(16,46,W-32,22)]];
    _allOffButton=[self button:@"全機能をOFF" frame:CGRectMake(16,80,W-32,44) action:@selector(allFeaturesOff)];
    _allOffButton.accessibilityLabel=@"全機能をOFF";[c addSubview:_allOffButton];
    _resetButton=[self button:@"初期設定に戻す" frame:CGRectMake(16,136,W-32,44) action:@selector(confirmReset)];
    _resetButton.accessibilityLabel=@"初期設定に戻す";[c addSubview:_resetButton];
    [c addSubview:[self smallLabel:@"数値とトグルを初期値に戻します" frame:CGRectMake(16,190,W-32,22)]];
    UIView *footer=[[UIView alloc]initWithFrame:CGRectMake(0,ActionY-FooterH,W,FooterH)];footer.autoresizingMask=UIViewAutoresizingFlexibleTopMargin;footer.backgroundColor=[UIColor colorWithRed:.14 green:.10 blue:.24 alpha:.80];[p addSubview:footer];
    _keepSwitch=[self switchFor:@"機能保持" right:164 centerY:26 container:footer action:@selector(keepChanged) value:_keep];
    [footer addSubview:[self smallLabel:@"機能保持" frame:CGRectMake(16,5,CGRectGetMinX(_keepSwitch.frame)-22,42)]];
    UISwitch *logout=[self switchFor:@"ログアウト" right:324 centerY:26 container:footer action:NULL value:NO];logout.enabled=NO;
    [footer addSubview:[self smallLabel:@"ログアウト" frame:CGRectMake(176,5,CGRectGetMinX(logout.frame)-182,42)]];
    _privacySwitch=[self switchFor:@"スクリーンショット無効" right:324 centerY:68 container:footer action:@selector(privacyChanged) value:_privacy];
    _privacyLabel=[self smallLabel:@"スクリーンショット無効" frame:CGRectMake(16,47,CGRectGetMinX(_privacySwitch.frame)-22,42)];[footer addSubview:_privacyLabel];
    UIView *actions=[[UIView alloc]initWithFrame:CGRectMake(0,ActionY,W,ActionH)];actions.backgroundColor=[UIColor colorWithRed:.14 green:.10 blue:.24 alpha:.84];[p addSubview:actions];
    [actions addSubview:[self button:@"アプリ終了" frame:CGRectMake(16,8,148,36) action:@selector(confirmExit)]];
    [actions addSubview:[self button:@"閉じる" frame:CGRectMake(176,8,148,36) action:@selector(closeMenu)]];
    UIButton *launcher=[UIButton buttonWithType:UIButtonTypeCustom];launcher.frame=CGRectMake(0,0,Side,Side);launcher.backgroundColor=UIColor.clearColor;launcher.accessibilityLabel=@"AUTOCAT JP メニュー";
    NSBundle *bundle=[NSBundle bundleForClass:TsumController.class];NSMutableArray<UIImage *> *frames=[NSMutableArray arrayWithCapacity:8];
    for(NSUInteger i=0;i<8;i++){NSString *name=[NSString stringWithFormat:@"%02lu",(unsigned long)i];NSString *path=[bundle pathForResource:name ofType:@"png" inDirectory:@"MenuIconFrames"];UIImage *frame=path?[UIImage imageWithContentsOfFile:path]:nil;if(!frame)break;[frames addObject:frame];}
    if(frames.count){UIImageView *icon=[[UIImageView alloc]initWithImage:frames.firstObject];icon.frame=launcher.bounds;icon.contentMode=UIViewContentModeScaleAspectFit;icon.userInteractionEnabled=NO;[launcher addSubview:icon];if(frames.count==8){icon.animationImages=frames;icon.animationDuration=.8;icon.animationRepeatCount=0;_launcherAnimation=icon;[icon startAnimating];}}
    else{launcher.titleLabel.font=[UIFont boldSystemFontOfSize:12];[launcher setTitle:@"AUTOCAT JP" forState:UIControlStateNormal];[launcher setTitleColor:Accent() forState:UIControlStateNormal];}
    [launcher addTarget:self action:@selector(openMenu) forControlEvents:UIControlEventTouchUpInside];_surface.launcher=launcher;[_surface addSubview:launcher];
    UIPanGestureRecognizer *g=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(drag:)];[launcher addGestureRecognizer:g];
    _panelDrag=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(drag:)];_panelDrag.delegate=self;_panelDrag.maximumNumberOfTouches=2;[p addGestureRecognizer:_panelDrag];[_scroll.panGestureRecognizer requireGestureRecognizerToFail:_panelDrag];
    UILongPressGestureRecognizer *hold=[[UILongPressGestureRecognizer alloc]initWithTarget:self action:@selector(holdDrag:)];hold.minimumPressDuration=.28;hold.allowableMovement=10;hold.cancelsTouchesInView=YES;[p addGestureRecognizer:hold];
    _coin.enabled=_medal.enabled=_expSwitch.enabled=_factorSwitch.enabled=_scoreSwitch.enabled=_scoreFactorSwitch.enabled=_instantSwitch.enabled=_freezeSwitch.enabled=_gachaSwitch.enabled=_tsumExpSwitch.enabled=_speedSwitch.enabled=_myTsumSwitch.enabled=_matchSkipSwitch.enabled=_infiniteFeverSwitch.enabled=_instantFeverSwitch.enabled=_config!=nullptr;if(!_config){_status.text=_medalStatus.text=_expStatus.text=_factorStatus.text=_scoreStatus.text=_scoreFactorStatus.text=_tsumExpStatus.text=@"対象バイナリ不一致";_status.textColor=_medalStatus.textColor=_expStatus.textColor=_factorStatus.textColor=_scoreStatus.textColor=_scoreFactorStatus.textColor=_tsumExpStatus.textColor=UIColor.systemRedColor;}
    [self refreshPresets];[self refreshSummary];[self selectPage:_tabs[MIN(_pageIndex,(NSUInteger)2)]];
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gesture shouldReceiveTouch:(UITouch *)touch {
    if (gesture != _panelDrag) return YES;
    for (UIView *view = touch.view; view && view != _surface.panel; view = view.superview) {
        if ([view isKindOfClass:UIControl.class]) return NO;
    }
    return YES;
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gesture {
    if (gesture != _panelDrag || _panelDrag.numberOfTouches > 1) return YES;
    CGPoint origin = [_panelDrag locationInView:_scroll];
    if (!CGRectContainsPoint(_scroll.bounds, origin)) return YES;

    CGPoint velocity = [_panelDrag velocityInView:_surface];
    if (fabs(velocity.x) >= fabs(velocity.y)) return YES;

    // Vertical gestures scroll while the list can move in that direction.
    UIEdgeInsets inset = _scroll.adjustedContentInset;
    CGFloat top = -inset.top;
    CGFloat bottom = MAX(top, _scroll.contentSize.height - CGRectGetHeight(_scroll.bounds) + inset.bottom);
    if (bottom - top <= 1) return YES;
    return velocity.y > 0 ? _scroll.contentOffset.y <= top + 1 : _scroll.contentOffset.y >= bottom - 1;
}

- (void)holdDrag:(UILongPressGestureRecognizer *)gesture {
    CGPoint touch=[gesture locationInView:_surface];
    if(gesture.state==UIGestureRecognizerStateBegan){_lastHold=touch;return;}
    if(gesture.state!=UIGestureRecognizerStateChanged&&gesture.state!=UIGestureRecognizerStateEnded)return;
    CGPoint a=_surface.anchor;_surface.anchor=CGPointMake(a.x+touch.x-_lastHold.x,a.y+touch.y-_lastHold.y);_lastHold=touch;[_surface layoutMenu];
}
- (void)confirmExit{
    UIViewController *vc=_window.rootViewController;while(vc.presentedViewController)vc=vc.presentedViewController;if(!vc)return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:nil message:@"アプリを終了しますか？" preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"キャンセル" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action){exit(0);}]];[vc presentViewController:a animated:YES completion:nil];
}
- (void)attach{
    UIWindow *w=[self activeWindow];if(!w)return;
    if(!_surface)[self buildUI];
    if(_window!=w||_surface.superview!=w){[_surface removeFromSuperview];_window=w;_surface.frame=w.bounds;[w addSubview:_surface];[_surface layoutMenu];}
    [w bringSubviewToFront:_surface];
    if(_privacy&&![_surface setCaptureProtection:YES]){_privacy=NO;[_privacySwitch setOn:NO animated:NO];_privacySwitch.enabled=NO;_privacyLabel.text=@"このiOSでは利用不可";[self save];}
}
- (void)start{
    _config=ConfigPointer();[self load];if(!_config){_enabled=NO;_medalEnabled=NO;_expMode=0;_scoreMode=0;_timerMode=0;_gachaEnabled=NO;_tsumExpEnabled=NO;_speedEnabled=NO;_myTsumEnabled=NO;_infiniteFeverEnabled=NO;_instantFeverEnabled=NO;}[self publish];
    NSNotificationCenter *n=NSNotificationCenter.defaultCenter;
    [n addObserver:self selector:@selector(active:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [n addObserver:self selector:@selector(windowChanged:) name:UIWindowDidBecomeKeyNotification object:nil];
    [self attach];
}
- (void)dealloc{[NSNotificationCenter.defaultCenter removeObserver:self];}
- (void)drag:(UIPanGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateChanged &&
        gesture.state != UIGestureRecognizerStateEnded) return;
    CGPoint translation = [gesture translationInView:_surface];
    CGPoint anchor = _surface.anchor;
    _surface.anchor = CGPointMake(anchor.x + translation.x, anchor.y + translation.y);
    [_surface layoutMenu];
    [gesture setTranslation:CGPointZero inView:_surface];
}

- (void)openMenu{_surface.panel.hidden=NO;_surface.launcher.hidden=YES;[_launcherAnimation stopAnimating];[_surface setNeedsLayout];}
- (void)publish{
    if(_config){Publish(_config,_enabled,_amount,tsum::kCoinMax);Publish(_config+1,_medalEnabled,_medalAmount,tsum::kMedalMax);__atomic_store_n(reinterpret_cast<uint64_t *>(_config+2),tsum::packExp(_expMode,_expAmount,_factor),__ATOMIC_RELEASE);__atomic_store_n(reinterpret_cast<uint64_t *>(_config+4),tsum::packExp(_scoreMode,_scoreAmount,_scoreFactor),__ATOMIC_RELEASE);__atomic_store_n(_config+6,_timerMode,__ATOMIC_RELEASE);__atomic_store_n(_config+7,0u,__ATOMIC_RELEASE);__atomic_store_n(_config+8,_gachaEnabled?1u:0u,__ATOMIC_RELEASE);Publish(_config+9,_tsumExpEnabled,_tsumExpFactor,tsum::kMax);uint32_t speedBits=0;if(_speedEnabled&&_speedIndex<SpeedCount){const float speed=SpeedValues[_speedIndex];std::memcpy(&speedBits,&speed,sizeof(speedBits));}__atomic_store_n(_config+10,speedBits,__ATOMIC_RELEASE);__atomic_store_n(_config+11,_myTsumEnabled?1u:0u,__ATOMIC_RELEASE);__atomic_store_n(_config+12,_infiniteFeverEnabled?1u:0u,__ATOMIC_RELEASE);__atomic_store_n(_config+13,_instantFeverEnabled?1u:0u,__ATOMIC_RELEASE);}
}
- (void)clampEditedField:(UITextField *)field{
    if(field.markedTextRange)return;
    const char *p=field.text.UTF8String;uint32_t n=0,strict=0;
    if(p&&tsum::parseClamped(p,n,tsum::kMax)&&!tsum::parse(p,strict,tsum::kMax)){
        field.text=[NSString stringWithFormat:@"%u",n];
    }
}
- (BOOL)commitField:(UITextField *)field{
    if(!_config)return YES;
    uint32_t *target=nullptr,max=0,min=0;UILabel *status=nil;
    if(field==_field){target=&_amount;max=tsum::kCoinMax;status=_status;}
    else if(field==_medalField){target=&_medalAmount;max=tsum::kMedalMax;status=_medalStatus;}
    else if(field==_expField){target=&_expAmount;max=tsum::kExpMax;status=_expStatus;}
    else if(field==_factorField){target=&_factor;max=tsum::kFactorMax;status=_factorStatus;}
    else if(field==_scoreField){target=&_scoreAmount;max=tsum::kMax;status=_scoreStatus;}
    else if(field==_scoreFactorField){target=&_scoreFactor;max=tsum::kMax;status=_scoreFactorStatus;}
    else if(field==_tsumExpField){target=&_tsumExpFactor;max=tsum::kMax;status=_tsumExpStatus;}
    else return NO;
    const char *p=field.text.UTF8String;uint32_t n=0;
    if(!p||!tsum::parseClamped(p,n,max)||n<min){status.text=@"0〜2,147,483,647の整数を入力";status.textColor=UIColor.systemRedColor;return NO;}
    *target=n;field.text=[NSString stringWithFormat:@"%u",n];status.text=@"";[self refreshPresets];[self publish];[self save];return YES;
}
- (void)done{
    for(UITextField *f in @[_field,_medalField,_expField,_factorField,_scoreField,_scoreFactorField,_tsumExpField]){
        if(f.isFirstResponder){
            if(![self commitField:f])return;
            [f resignFirstResponder];
            break;
        }
    }
    [_surface endEditing:YES];
}
- (BOOL)textFieldShouldReturn:(UITextField *)field{
    if(![self commitField:field])return NO;
    [field resignFirstResponder];
    [_surface endEditing:YES];
    return NO;
}
- (void)textFieldDidEndEditing:(UITextField *)field{[self commitField:field];}
- (void)closeMenu{
    UITextField *invalid=nil;
    for(UITextField *f in @[_field,_medalField,_expField,_factorField,_scoreField,_scoreFactorField,_tsumExpField])if(![self commitField:f]&&!invalid)invalid=f;
    if(invalid){[self selectPage:_tabs[0]];[self fieldFocused:invalid];return;}
    [_surface endEditing:YES];_surface.panel.hidden=YES;_surface.launcher.hidden=NO;[_launcherAnimation startAnimating];[_surface setNeedsLayout];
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
- (void)expChanged{
    if(_expSwitch.on){if(![self commitField:_expField]){[_expSwitch setOn:NO animated:YES];return;}_expMode=1;[_factorSwitch setOn:NO animated:YES];}
    else if(_expMode==1)_expMode=0;
    [self publish];[self save];
}
- (void)factorChanged{
    if(_factorSwitch.on){if(![self commitField:_factorField]){[_factorSwitch setOn:NO animated:YES];return;}_expMode=2;[_expSwitch setOn:NO animated:YES];}
    else if(_expMode==2)_expMode=0;
    [self publish];[self save];
}
- (void)expPreset:(UIButton *)sender{
    _expField.text=[NSString stringWithFormat:@"%ld",(long)sender.tag];[self commitField:_expField];[_expField resignFirstResponder];
}
- (void)factorPreset:(UIButton *)sender{
    _factorField.text=[NSString stringWithFormat:@"%ld",(long)sender.tag];[self commitField:_factorField];[_factorField resignFirstResponder];
}
- (void)scoreChanged{
    if(_scoreSwitch.on){if(![self commitField:_scoreField]){[_scoreSwitch setOn:NO animated:YES];return;}_scoreMode=1;[_scoreFactorSwitch setOn:NO animated:YES];}
    else if(_scoreMode==1)_scoreMode=0;
    [self publish];[self save];
}
- (void)scoreFactorChanged{
    if(_scoreFactorSwitch.on){if(![self commitField:_scoreFactorField]){[_scoreFactorSwitch setOn:NO animated:YES];return;}_scoreMode=2;[_scoreSwitch setOn:NO animated:YES];}
    else if(_scoreMode==2)_scoreMode=0;
    [self publish];[self save];
}
- (void)scorePreset:(UIButton *)sender{
    _scoreField.text=[NSString stringWithFormat:@"%ld",(long)sender.tag];[self commitField:_scoreField];[_scoreField resignFirstResponder];
}
- (void)scoreFactorPreset:(UIButton *)sender{
    _scoreFactorField.text=[NSString stringWithFormat:@"%ld",(long)sender.tag];[self commitField:_scoreFactorField];[_scoreFactorField resignFirstResponder];
}
- (void)instantChanged{
    if(_instantSwitch.on){_timerMode=1;[_freezeSwitch setOn:NO animated:YES];[_matchSkipSwitch setOn:NO animated:YES];}
    else if(_timerMode==1)_timerMode=0;
    [self publish];[self save];
}
- (void)freezeChanged{
    if(_freezeSwitch.on){_timerMode=2;[_instantSwitch setOn:NO animated:YES];[_matchSkipSwitch setOn:NO animated:YES];}
    else if(_timerMode==2)_timerMode=0;
    [self publish];[self save];
}
- (void)gachaChanged{_gachaEnabled=_gachaSwitch.on&&_config!=nullptr;[self publish];[self save];}
- (void)tsumExpChanged{
    if(_tsumExpSwitch.on&&![self commitField:_tsumExpField]){[_tsumExpSwitch setOn:NO animated:YES];return;}
    _tsumExpEnabled=_tsumExpSwitch.on&&_config!=nullptr;[self publish];[self save];
}
- (void)tsumExpPreset:(UIButton *)sender{
    _tsumExpField.text=[NSString stringWithFormat:@"%ld",(long)sender.tag];[self commitField:_tsumExpField];[_tsumExpField resignFirstResponder];
}
- (void)refreshSpeed{
    _speedValue.text=[NSString stringWithFormat:@"%g倍",(double)SpeedValues[_speedIndex]];
    _speedBack.enabled=_config!=nullptr&&_speedIndex>0;
    _speedForward.enabled=_config!=nullptr&&_speedIndex+1<SpeedCount;
}
- (void)adjustSpeed:(UIButton *)sender{
    const NSInteger next=(NSInteger)_speedIndex+sender.tag;
    if(!_config||next<0||next>=(NSInteger)SpeedCount)return;
    _speedIndex=(uint32_t)next;
    [self refreshSpeed];[self publish];[self save];
}
- (void)speedChanged{
    _speedEnabled=_speedSwitch.on&&_config!=nullptr;[self publish];[self save];
}
- (void)myTsumChanged{_myTsumEnabled=_myTsumSwitch.on&&_config!=nullptr;[self publish];[self save];}
- (void)matchSkipChanged{
    if(_matchSkipSwitch.on){_timerMode=3;[_instantSwitch setOn:NO animated:YES];[_freezeSwitch setOn:NO animated:YES];}
    else if(_timerMode==3)_timerMode=0;
    [self publish];[self save];
}
- (void)infiniteFeverChanged{_infiniteFeverEnabled=_infiniteFeverSwitch.on&&_config!=nullptr;[self publish];[self save];}
- (void)instantFeverChanged{_instantFeverEnabled=_instantFeverSwitch.on&&_config!=nullptr;[self publish];[self save];}
- (void)refreshSummary{
    if(!_summary)return;
    tsum::FeatureFlags f;
    f.coin=_enabled;f.medal=_medalEnabled;f.expAmount=_expMode==1;f.expFactor=_expMode==2;
    f.scoreAmount=_scoreMode==1;f.scoreFactor=_scoreMode==2;
    f.instant=_timerMode==1;f.freeze=_timerMode==2;f.matchSkip=_timerMode==3;
    f.myTsum=_myTsumEnabled;f.tsumExp=_tsumExpEnabled;f.speed=_speedEnabled;
    f.infiniteFever=_infiniteFeverEnabled;f.instantFever=_instantFeverEnabled;f.gacha=_gachaEnabled;
    _summary.text=[NSString stringWithFormat:@"有効な機能: %u / %u",tsum::enabledCount(f),tsum::kFeatureCount];
}
- (void)allFeaturesOff{
    _enabled=_medalEnabled=_gachaEnabled=_tsumExpEnabled=_speedEnabled=_myTsumEnabled=_infiniteFeverEnabled=_instantFeverEnabled=NO;
    _expMode=_scoreMode=_timerMode=0;
    for(UISwitch *s in @[_coin,_medal,_expSwitch,_factorSwitch,_scoreSwitch,_scoreFactorSwitch,_instantSwitch,_freezeSwitch,_gachaSwitch,_tsumExpSwitch,_speedSwitch,_myTsumSwitch,_matchSkipSwitch,_infiniteFeverSwitch,_instantFeverSwitch])[s setOn:NO animated:YES];
    [self publish];[self save];
}
- (void)confirmReset{
    UIWindow *w=[self activeWindow];if(!w)return;
    UIViewController *vc=w.rootViewController;while(vc.presentedViewController)vc=vc.presentedViewController;if(!vc)return;
    UIAlertController *a=[UIAlertController alertControllerWithTitle:@"初期設定に戻しますか？" message:@"数値とトグルをすべて初期値に戻します。" preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"キャンセル" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"戻す" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *action){[self resetDefaults];}]];[vc presentViewController:a animated:YES completion:nil];
}
- (void)resetDefaults{
    _keep=YES;_enabled=_medalEnabled=_gachaEnabled=_tsumExpEnabled=_speedEnabled=_myTsumEnabled=_infiniteFeverEnabled=_instantFeverEnabled=NO;
    _amount=5;_medalAmount=5;_expAmount=10000;_factor=1000;_expMode=0;_scoreAmount=1000000;_scoreFactor=2;_scoreMode=0;_timerMode=0;_tsumExpFactor=1000;_speedIndex=0;
    _field.text=@"5";_medalField.text=@"5";_expField.text=@"10000";_factorField.text=@"1000";_scoreField.text=@"1000000";_scoreFactorField.text=@"2";_tsumExpField.text=@"1000";
    for(UISwitch *s in @[_coin,_medal,_expSwitch,_factorSwitch,_scoreSwitch,_scoreFactorSwitch,_instantSwitch,_freezeSwitch,_gachaSwitch,_tsumExpSwitch,_speedSwitch,_myTsumSwitch,_matchSkipSwitch,_infiniteFeverSwitch,_instantFeverSwitch])[s setOn:NO animated:YES];
    [_keepSwitch setOn:YES animated:YES];
    if(_config){_status.text=_medalStatus.text=_expStatus.text=_factorStatus.text=_scoreStatus.text=_scoreFactorStatus.text=_tsumExpStatus.text=@"";}
    [self refreshPresets];[self refreshSpeed];[self publish];[self save];
}
- (void)keepChanged{_keep=_keepSwitch.on;[self save];}
- (void)privacyChanged{
    BOOL wanted=_privacySwitch.on;
    if(![_surface setCaptureProtection:wanted]){[_privacySwitch setOn:NO animated:YES];_privacySwitch.enabled=NO;_privacyLabel.text=@"このiOSでは利用不可";wanted=NO;}
    _privacy=wanted;[self save];
}
- (void)active:(NSNotification *)n{(void)n;[self attach];}
- (void)windowChanged:(NSNotification *)n{(void)n;dispatch_async(dispatch_get_main_queue(),^{[self attach];});}
@end

__attribute__((constructor)) static void TsumLoad(){
    dispatch_async(dispatch_get_main_queue(),^{static TsumController *controller;controller=[TsumController new];[controller start];});
}
