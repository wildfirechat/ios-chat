//
//  ContactTableViewCell.m
//  WFChat UIKit
//
//  Created by WF Chat on 2017/10/28.
//  Copyright © 2017年 WildFireChat. All rights reserved.
//

#import "WFCUContactTableViewCell.h"
#import <WFChatClient/WFCChatClient.h>
#import <SDWebImage/SDWebImage.h>
#import "UIColor+YH.h"
#import "UIFont+YH.h"
#import "WFCUConfigManager.h"
#import "WFCUImage.h"

@interface WFCUContactTableViewCell ()
@property (nonatomic, strong)WFCCUserInfo *userInfo;
@property (nonatomic, strong)NSString *userId;
@property (nonatomic, strong)NSString *groupId;
@end

@implementation WFCUContactTableViewCell

- (void)awakeFromNib {
    [super awakeFromNib];
    // Initialization code
}

- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];

    // Configure the view for the selected state
}

- (void)onUserInfoUpdated:(NSNotification *)notification {
    NSArray<WFCCUserInfo *> *userInfoList = notification.userInfo[@"userInfoList"];
    for (WFCCUserInfo *userInfo in userInfoList) {
        if ([self.userId isEqualToString:userInfo.userId]) {
            [self updateUserInfo:userInfo];
            break;
        }
    }
}

- (void)setUserId:(NSString *)userId groupId:(NSString *)groupId {
    self.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
    _userId = userId;
    _groupId = groupId;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onUserInfoUpdated:) name:kUserInfoUpdated object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(updateOnlineState) name:kUserOnlineStateUpdated object:nil];
    
    WFCCUserInfo *userInfo = [[WFCCIMService sharedWFCIMService] getUserInfo:userId inGroup:groupId refresh:NO];
    if(userInfo.userId.length == 0) {
        userInfo = [[WFCCUserInfo alloc] init];
        userInfo.userId = userId;
    }
    
    [self updateUserInfo:userInfo];
}

- (void)setUserInfo:(WFCCUserInfo *)userInfo {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    _userId = userInfo.userId;
    _groupId = nil;
    self.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
    [self updateUserInfo:userInfo];
}

- (void)updateOnlineState {
    [self updateUserInfo:_userInfo];
}

- (void)updateUserInfo:(WFCCUserInfo *)userInfo {
    if(!userInfo) {
        return;
    }
    _userInfo = userInfo;
    
    
    [self.portraitView sd_setImageWithURL:[NSURL URLWithString:[userInfo.portrait stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding]] placeholderImage: [WFCUImage imageNamed:@"PersonalChat"]];
    
    if (userInfo.friendAlias.length) {
        self.nameLabel.text = userInfo.friendAlias;
    } else if (userInfo.groupAlias.length) {
        self.nameLabel.text = userInfo.groupAlias;
    } else if(userInfo.displayName.length > 0) {
        self.nameLabel.text = userInfo.displayName;
    } else {
        self.nameLabel.text = [NSString stringWithFormat:@"user<%@>", userInfo.userId];
    }

    if([WFCCUtilities isExternalTarget:userInfo.userId]) {
        NSString *domainId = [WFCCUtilities getExternalDomain:userInfo.userId];
        self.nameLabel.attributedText = [WFCCUtilities getExternal:domainId withName:self.nameLabel.text withColor:[WFCUConfigManager globalManager].externalNameColor withSize:12];
    } else {
        if ([[WFCCIMService sharedWFCIMService] isEnableUserOnlineState]) {
            WFCCUserOnlineState *state = [[WFCCIMService sharedWFCIMService] getUserOnlineState:self.userId];
            BOOL online = NO;
            BOOL hasMobileSession = NO;
            long long mobileLastSeen = 0;
            if(state.clientStates.count) { //有设备在线
                if(state.customState.state != 4) { //没有设置为隐身
                    for (WFCCClientState *cs in state.clientStates) {
                        if(cs.state == 0) {
                            online = YES;
                            break;
                        }
                        if(cs.state == 1 && (cs.platform == 1 || cs.platform == 2)) {
                            hasMobileSession = YES;
                            if(mobileLastSeen < cs.lastSeen) {
                                mobileLastSeen = cs.lastSeen;
                            }
                        }
                    }
                }
            }
            self.onlineView.hidden = !(online || hasMobileSession);
            if(!online && hasMobileSession && mobileLastSeen > 0) {
                NSString *strSeenTime = nil;
                long long duration = [[[NSDate alloc] init] timeIntervalSince1970] - (mobileLastSeen/1000);
                int days = (int)(duration / 86400);
                if(days) {
                    strSeenTime = [NSString stringWithFormat:@"%d天前", days];
                } else {
                    int hours = (int)(duration/3600);
                    if(hours) {
                        strSeenTime = [NSString stringWithFormat:@"%d时前", hours];
                    } else {
                        int mins = (int)(duration/60);
                        if(mins) {
                            strSeenTime = [NSString stringWithFormat:@"%d分前", mins];
                        } else {
                            strSeenTime = [NSString stringWithFormat:@"不久前"];
                        }
                    }
                }
                self.nameLabel.text = [NSString stringWithFormat:@"%@(%@)", self.nameLabel.text, strSeenTime];
            }
        }
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat portraitSize = 40 + ([WFCUConfigManager globalManager].fontScale - 1.0) * 4;
    self.portraitView.frame = CGRectMake(16, (self.frame.size.height - portraitSize) / 2.0, portraitSize, portraitSize);
    CGFloat labelHeight = MAX(16, [WFCUConfigManager scaledSize:17]);
    //按 cell 自己的宽度排，不是屏幕宽：iPad 上通讯录在 320 宽的左栏里、选人页在右栏里。
    //iPhone 上 cell 宽恒等于表宽、表宽恒等于屏幕宽，取值一个没变。
    self.nameLabel.frame = CGRectMake(16 + portraitSize + 11, (self.frame.size.height - labelHeight) / 2.0, self.bounds.size.width - (16 + portraitSize + 11), labelHeight);
    if (_onlineView) {
        //在线小圆点是在 getter 里按屏幕宽定的位置，左栏里会落到栏外看不见
        _onlineView.frame = CGRectMake(self.bounds.size.width - 48, 16, 24, 24);
    }
}

- (UIImageView *)portraitView {
    if (!_portraitView) {
        _portraitView = [UIImageView new];
        _portraitView.layer.masksToBounds = YES;
        _portraitView.layer.cornerRadius = 3.f;
        [self.contentView addSubview:_portraitView];
    }
    return _portraitView;
}

- (UILabel *)nameLabel {
    if (!_nameLabel) {
        _nameLabel = [UILabel new];
        _nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
        _nameLabel.font = [UIFont scaledPingFangSCWithWeight:FontWeightStyleRegular size:16];
        [self.contentView addSubview:_nameLabel];
    }
    return _nameLabel;
}

- (UIImageView *)onlineView {
    if([[WFCCIMService sharedWFCIMService] isEnableUserOnlineState]) {
        if (!_onlineView) {
            _onlineView = [[UIImageView alloc] initWithFrame:CGRectMake([UIScreen mainScreen].bounds.size.width - 48, 16, 24, 24)];;
            _onlineView.image = [WFCUImage imageNamed:@"ic_online"];
            [self.contentView addSubview:_onlineView];
        }
    }
    return _onlineView;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}
@end
