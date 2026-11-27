//
//  ContactTableViewCell.h
//  WFChat UIKit
//
//  Created by WF Chat on 2017/10/28.
//  Copyright © 2017年 WildFireChat. All rights reserved.
//

#import <UIKit/UIKit.h>

@class WFCCUserInfo;

@interface WFCUContactTableViewCell : UITableViewCell
- (void)setUserId:(NSString *)userId groupId:(NSString *)groupId;
/** 直接展示指定用户信息（用于组织架构机器人，不依赖好友关系） */
- (void)setUserInfo:(WFCCUserInfo *)userInfo;
@property (nonatomic, strong)UIImageView *portraitView;
@property (nonatomic, strong)UILabel *nameLabel;

@property (nonatomic, strong)UIImageView *onlineView;

@property (nonatomic, assign, getter=isBig)BOOL big;
@end
