//
//  ContactSelectTableViewCell.m
//  WFChat UIKit
//
//  Created by WF Chat on 2017/10/25.
//  Copyright © 2017年 WildFireChat. All rights reserved.
//

#import "WFCUContactSelectTableViewCell.h"
#import <WFChatClient/WFCChatClient.h>
#import <SDWebImage/SDWebImage.h>
#import "WFCUConfigManager.h"
#import "UIColor+YH.h"
#import "UIFont+YH.h"
#import "WFCUImage.h"


@interface WFCUContactSelectTableViewCell()
@property(nonatomic, strong)UIImageView *checkImageView;
@property(nonatomic, strong)UIImageView *portraitView;
@end

@implementation WFCUContactSelectTableViewCell

- (void)awakeFromNib {
    [super awakeFromNib];
    // Initialization code
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat portraitSize = 40 + ([WFCUConfigManager globalManager].fontScale - 1.0) * 4;
    self.checkImageView.frame = CGRectMake(16, (self.frame.size.height - 20) / 2.0, 20, 20);
    self.portraitView.frame = CGRectMake(50, (self.frame.size.height - portraitSize) / 2.0, portraitSize, portraitSize);
    CGFloat labelHeight = MAX(16, [WFCUConfigManager scaledSize:16]);
    //按 cell 自己的宽度排，不是屏幕宽：iPad 上通讯录在 320 宽的左栏里、选人页在右栏里。
    //iPhone 上 cell 宽恒等于表宽、表宽恒等于屏幕宽，取值一个没变。
    self.nameLabel.frame = CGRectMake(50 + portraitSize + 12, (self.frame.size.height - labelHeight) / 2.0, self.bounds.size.width - (16 + 20 + 19 + portraitSize + 12) - 48, labelHeight);
}

- (UIImageView *)checkImageView {
    if (!_checkImageView) {
        _checkImageView = [[UIImageView alloc] initWithFrame:CGRectZero];
        [self.contentView addSubview:_checkImageView];
    }
    return _checkImageView;
}
- (UIImageView *)portraitView {
    if (!_portraitView) {
        _portraitView = [[UIImageView alloc] initWithFrame:CGRectZero];
        _portraitView.layer.masksToBounds = YES;
        _portraitView.layer.cornerRadius = 3.f;
        [self.contentView addSubview:_portraitView];
    }
    return _portraitView;
}

- (UILabel *)nameLabel {
    if(!_nameLabel) {
        _nameLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _nameLabel.font = [UIFont scaledPingFangSCWithWeight:FontWeightStyleRegular size:16];
               _nameLabel.textColor = [UIColor colorWithHexString:@"0x1d1d1d"];
        [self.contentView addSubview:_nameLabel];
    }
    return _nameLabel;
}
- (void)setDisabled:(BOOL)disabled {
    _disabled = disabled;
    if (disabled) {
        [self.checkImageView setAlpha:0.5];
    } else {
        [self.checkImageView setAlpha:1.f];
    }
}
- (void)setSelected:(BOOL)selected animated:(BOOL)animated {
    [super setSelected:selected animated:animated];

    // Configure the view for the selected state
}

- (void)setChecked:(BOOL)checked {
    _checked = checked;
    if (self.multiSelect) {
        if (checked) {
            self.checkImageView.image = [WFCUImage imageNamed:@"multi_selected"];
        } else {
            self.checkImageView.image = [WFCUImage imageNamed:@"multi_unselected"];
        }
    } else {
        if (checked) {
            self.checkImageView.image = [WFCUImage imageNamed:@"single_selected"];
        } else {
            self.checkImageView.image = [WFCUImage imageNamed:@"single_unselected"];
        }
    }
}
- (void)setMultiSelect:(BOOL)multiSelect {
    _multiSelect = multiSelect;
}

- (void)setFriendUid:(NSString *)friendUid {
    WFCCUserInfo *friendInfo = [[WFCCIMService sharedWFCIMService] getUserInfo:friendUid refresh:NO];
    if(!friendInfo) {
        friendInfo = [[WFCCUserInfo alloc] init];
        friendInfo.userId = friendUid;
    }
    [self setUserInfo:friendInfo];
}

- (void)setUserInfo:(WFCCUserInfo *)userInfo {
    _friendUid = userInfo.userId;
    self.nameLabel.textColor = [WFCUConfigManager globalManager].textColor;
    [self.portraitView sd_setImageWithURL:[NSURL URLWithString:[userInfo.portrait stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding]] placeholderImage: [WFCUImage imageNamed:@"PersonalChat"]];
    if (userInfo.friendAlias.length) {
        self.nameLabel.text = userInfo.friendAlias;
    } else if (userInfo.displayName.length) {
        self.nameLabel.text = userInfo.displayName;
    } else {
        self.nameLabel.text = userInfo.userId;
    }
    if([WFCCUtilities isExternalTarget:userInfo.userId]) {
        NSString *domainId = [WFCCUtilities getExternalDomain:userInfo.userId];
        self.nameLabel.attributedText = [WFCCUtilities getExternal:domainId withName:self.nameLabel.text withColor:[WFCUConfigManager globalManager].externalNameColor withSize:12];
    }
}
@end
